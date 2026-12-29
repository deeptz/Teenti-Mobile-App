import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// An error from the Teenti API (or from the connection).
///
/// [message] is a plain English sentence that is safe to show to the person.
/// Use [code] for logic (e.g. `unauthenticated`).
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message);

  /// HTTP status, or 0 when there was no connection at all.
  final int status;
  final String code;
  final String message;

  bool get isOffline => status == 0;

  /// The business's package isn't paid. The app shows the package screen.
  bool get isPackageUnpaid => code == 'package_unpaid';

  @override
  String toString() => message;
}

/// Keeps the device token in secure storage (Android Keystore / iOS Keychain).
class TokenStore {
  static const _key = 'teenti_device_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

/// Talks to https://teenti.com/api/mobile/v1 : adds the token, parses
/// `{ "data": ... }` / `{ "error": ... }` and retries safely after dropped
/// connections.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  static const String baseUrl = 'https://teenti.com/api/mobile/v1';
  static const Duration timeout = Duration(seconds: 30);

  final http.Client _http;
  final TokenStore tokens = TokenStore();

  /// The current device token (null when signed out).
  String? token;

  /// Called when the server says the token is no longer valid (401
  /// `unauthenticated`): clear everything and go to the sign-in screen.
  void Function()? onUnauthenticated;

  /// Called when the business hasn't paid for its Teenti package (402
  /// `package_unpaid`), from any call. The person stays signed in.
  void Function(String message)? onPackageUnpaid;

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(
      String path, {
        Object? body,
        String? idempotencyKey,
        bool auth = true,
      }) =>
      _send('POST', path,
          body: body ?? <String, dynamic>{},
          idempotencyKey: idempotencyKey,
          auth: auth);

  Future<Map<String, dynamic>> patch(String path, {required Object body}) =>
      _send('PATCH', path, body: body);

  // ------------------------------------------------------------------

  Uri _uri(String path, Map<String, dynamic>? query) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) q[k] = '$v';
    });
    final uri = Uri.parse('$baseUrl$path');
    return q.isEmpty ? uri : uri.replace(queryParameters: q);
  }

  Future<Map<String, dynamic>> _send(
      String method,
      String path, {
        Map<String, dynamic>? query,
        Object? body,
        String? idempotencyKey,
        bool auth = true,
      }) async {
    var inProgressRetries = 0;
    var networkFailures = 0;

    while (true) {
      try {
        final req = http.Request(method, _uri(path, query));
        req.headers['Accept'] = 'application/json';
        if (auth && token != null) {
          req.headers['Authorization'] = 'Bearer $token';
        }
        if (idempotencyKey != null) {
          req.headers['Idempotency-Key'] = idempotencyKey;
        }
        if (body != null) {
          req.headers['Content-Type'] = 'application/json';
          req.body = jsonEncode(body);
        }
        final streamed = await _http.send(req).timeout(timeout);
        final res = await http.Response.fromStream(streamed);
        return _handle(res);
      } on ApiException catch (e) {
        // The same Idempotency-Key is still being processed: wait and retry.
        if (e.code == 'request_in_progress' && inProgressRetries < 4) {
          inProgressRetries++;
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          continue;
        }
        rethrow;
      } catch (e) {
        final isNetwork = e is TimeoutException ||
            e is SocketException ||
            e is http.ClientException ||
            e is HandshakeException;
        if (!isNetwork) rethrow;
        networkFailures++;
        // Reading is always safe to repeat. Writing is only safe with an
        // Idempotency-Key (the server then never records it twice).
        final safe = method == 'GET' || idempotencyKey != null;
        if (safe && networkFailures <= 2) {
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        throw const ApiException(
            0, 'offline', 'No connection. Check your internet and try again.');
      }
    }
  }

  Map<String, dynamic> _handle(http.Response res) {
    Map<String, dynamic> body = <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {
      // Not JSON (for example an HTML error page): handled below.
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    final err = body['error'];
    final code =
        (err is Map ? err['code'] : null)?.toString() ?? 'server_error';
    final message = (err is Map ? err['message'] : null)?.toString() ??
        'Something went wrong. Please try again.';

    if (res.statusCode == 401 && code == 'unauthenticated') {
      onUnauthenticated?.call();
    }
    final error = ApiException(res.statusCode, code, message);
    if (error.isPackageUnpaid) onPackageUnpaid?.call(message);
    throw error;
  }
}
