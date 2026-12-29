import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/i18n.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// The owner must open the link in the confirmation email before signing in.
///
/// The password is only kept in memory for "I've confirmed my email". It is
/// never saved on the phone. Pops with `true` for "Wrong email?".
class CheckEmailScreen extends StatefulWidget {
  const CheckEmailScreen({
    super.key,
    required this.email,
    required this.password,
    required this.message,
  });

  final String email;
  final String password;

  /// From the server: shown as it is.
  final String message;

  @override
  State<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends State<CheckEmailScreen> {
  bool _busy = false;
  String? _info;
  String? _error;
  Timer? _timer;
  int _wait = 0; // seconds until the link can be sent again

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _confirmed() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _info = null;
      _error = null;
    });
    try {
      await appState.signIn(widget.email, widget.password);
      // Success: the app closes this screen and shows the home screen.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _resend() async {
    HapticFeedback.selectionClick();
    setState(() {
      _wait = 60;
      _info = null;
      _error = null;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
    try {
      final message = await api.resendConfirmation(widget.email);
      if (mounted) setState(() => _info = message);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Check your email'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.mark_email_unread_outlined,
                      size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: 20),
                  Text(
                    widget.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _info ?? widget.message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _busy ? null : _confirmed,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(tr('I\'ve confirmed my email')),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy || _wait > 0 ? null : _resend,
                    child: Text(_wait > 0
                        ? '${tr('Send the link again')} ($_wait)'
                        : tr('Send the link again')),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed:
                        _busy ? null : () => Navigator.of(context).pop(true),
                    child: Text(tr('Wrong email?')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
