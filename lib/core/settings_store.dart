import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers the theme and language on this phone. They stay after signing
/// out. Uses the storage the app already has, so no extra package is needed.
class SettingsStore {
  static const _themeKey = 'teenti_theme';
  static const _languageKey = 'teenti_language';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// 'dark' or 'light', or null when nothing was chosen yet.
  Future<String?> readTheme() => _read(_themeKey);
  Future<void> writeTheme(String value) => _write(_themeKey, value);

  /// 'en' or 'sw', or null when nothing was chosen yet.
  Future<String?> readLanguage() => _read(_languageKey);
  Future<void> writeLanguage(String value) => _write(_languageKey, value);

  // A setting that can't be saved must never stop the app.
  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {}
  }
}
