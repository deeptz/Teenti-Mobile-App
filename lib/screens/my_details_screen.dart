import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/settings_tile.dart';

/// What the person can change about themselves with a code.
/// The names are the values of `change` in the API.
enum DetailChange { password, email, phone }

/// Opens the form for one change. The code comes after it.
void openChange(BuildContext context, DetailChange change) {
  HapticFeedback.selectionClick();
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ChangeDetailScreen(change: change),
  ));
}

/// The signed-in person's own details. Only opened when the server can send
/// codes (see [Me.canVerifyByEmail]).
class MyDetailsScreen extends StatelessWidget {
  const MyDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final u = appState.me?.user;
        const chevron = Icon(Icons.chevron_right_rounded, size: 20);
        return Scaffold(
          appBar: AppBar(title: Text(tr('My details'))),
          body: u == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          SettingsTile(
                            leading: const Icon(Icons.person_outline_rounded),
                            title: tr('Name'),
                            subtitle: u.name,
                          ),
                          SettingsTile(
                            leading: const Icon(Icons.mail_outline_rounded),
                            title: tr('Email'),
                            subtitle: u.email,
                            trailing: chevron,
                            onTap: () =>
                                openChange(context, DetailChange.email),
                          ),
                          SettingsTile(
                            leading: const Icon(Icons.phone_iphone_rounded),
                            title: tr('Phone number'),
                            subtitle: u.phone ?? tr('Not added'),
                            trailing: chevron,
                            onTap: () =>
                                openChange(context, DetailChange.phone),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

/// Step 1: the current password and the new value. The server checks the
/// password and sends the code; nothing is changed yet.
class ChangeDetailScreen extends StatefulWidget {
  const ChangeDetailScreen({super.key, required this.change});

  final DetailChange change;

  @override
  State<ChangeDetailScreen> createState() => _ChangeDetailScreenState();
}

class _ChangeDetailScreenState extends State<ChangeDetailScreen> {
  final _current = TextEditingController();
  final _value = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _isPassword => widget.change == DetailChange.password;

  @override
  void dispose() {
    _current.dispose();
    _value.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String get _newValue => switch (widget.change) {
        DetailChange.password => _value.text,
        DetailChange.email => _value.text.trim(),
        DetailChange.phone => toInternational(_value.text),
      };

  /// What is wrong with the form, or null.
  String? _problem() {
    if (_current.text.isEmpty) return tr('Enter your current password.');
    switch (widget.change) {
      case DetailChange.password:
        if (_value.text.length < 8) {
          return tr('The new password needs at least 8 characters.');
        }
        if (_value.text != _repeat.text) {
          return tr('The new passwords do not match.');
        }
      case DetailChange.email:
        if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(_newValue)) {
          return tr('Enter a valid email address.');
        }
        if (_newValue.toLowerCase() ==
            appState.me?.user.email.toLowerCase()) {
          return tr('This is already your email.');
        }
      case DetailChange.phone:
        final digits = digitsOnly(_newValue).length;
        if (digits < 9 || digits > 15) {
          return tr('Enter a valid phone number.');
        }
    }
    return null;
  }

  Future<CodeRequest> _requestCode() => api.requestCode(
        change: widget.change.name,
        currentPassword: _current.text,
        // A new password is only sent together with the code.
        value: _isPassword ? null : _newValue,
      );

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final problem = _problem();
    setState(() {
      _error = problem;
      _busy = problem == null;
    });
    if (problem != null) return;
    try {
      final request = await _requestCode();
      if (!mounted) return;
      setState(() => _busy = false);
      final done = await Navigator.of(context).push(MaterialPageRoute<bool>(
        builder: (_) => EnterCodeScreen(
          request: request,
          newPassword: _isPassword ? _value.text : null,
          onResend: _requestCode,
        ),
      ));
      if (done != true || !mounted) return;
      toast(
        context,
        tr(switch (widget.change) {
          DetailChange.password => 'Password changed.',
          DetailChange.email => 'Email changed.',
          DetailChange.phone => 'Phone number changed.',
        }),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    IconData icon,
    String label, {
    String? help,
    bool secret = false,
    TextInputType? keyboard,
    Iterable<String>? autofill,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: controller,
          enabled: !_busy,
          obscureText: secret,
          autocorrect: false,
          enableSuggestions: !secret,
          keyboardType: keyboard,
          autofillHints: autofill,
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            labelText: label,
            helperText: help,
            helperMaxLines: 3,
            prefixIcon: Icon(icon, size: 20),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(switch (widget.change) {
          DetailChange.password => 'Change password',
          DetailChange.email => 'Change email',
          DetailChange.phone => 'Change phone number',
        })),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(_current, Icons.lock_outline_rounded, tr('Current password'),
              secret: true, autofill: const [AutofillHints.password]),
          ...switch (widget.change) {
            DetailChange.password => [
                _field(_value, Icons.lock_reset_rounded, tr('New password'),
                    help: tr('At least 8 characters'),
                    secret: true,
                    autofill: const [AutofillHints.newPassword]),
                _field(_repeat, Icons.check_circle_outline_rounded,
                    tr('Repeat new password'),
                    secret: true),
              ],
            DetailChange.email => [
                _field(_value, Icons.mail_outline_rounded, tr('New email'),
                    help: tr('We will send a code to this address.'),
                    keyboard: TextInputType.emailAddress,
                    autofill: const [AutofillHints.email]),
              ],
            DetailChange.phone => [
                _field(_value, Icons.phone_iphone_rounded,
                    tr('New phone number'),
                    help: tr('We will send a code to your email.'),
                    keyboard: TextInputType.phone,
                    autofill: const [AutofillHints.telephoneNumber]),
              ],
          },
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _error!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy ? const _ButtonSpinner() : Text(tr('Send code')),
          ),
        ],
      ),
    );
  }
}

/// Step 2: the code from the email. The server makes the change when the code
/// is right. Pops with `true` when it is done.
class EnterCodeScreen extends StatefulWidget {
  const EnterCodeScreen({
    super.key,
    required this.request,
    required this.onResend,
    this.newPassword,
  });

  final CodeRequest request;
  final Future<CodeRequest> Function() onResend;
  final String? newPassword;

  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  static const _length = 6;

  final _code = TextEditingController();
  late CodeRequest _request = widget.request;
  Timer? _timer;
  late int _wait; // seconds until another code can be sent
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _startWait();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startWait() {
    _wait = _request.resendIn;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_wait <= 1) t.cancel();
      setState(() => _wait--);
    });
  }

  Future<void> _confirm() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await api.confirmCode(_request.id, _code.text,
          newPassword: widget.newPassword);
      await appState.refreshMe();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  Future<void> _resend() async {
    HapticFeedback.selectionClick();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      final fresh = await widget.onResend();
      if (!mounted) return;
      _code.clear();
      setState(() {
        _busy = false;
        _request = fresh;
        _info = tr('We sent a new code.');
        _startWait();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    return PopScope(
      canPop: !_busy, // the change may be going through right now
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Enter the code'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${tr('We sent a 6-digit code to')} ${_request.sentTo}',
              style: text.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(_length),
              ],
              style: text.bodyMedium?.tabular,
              decoration: InputDecoration(
                labelText: tr('Code'),
                prefixIcon: const Icon(Icons.pin_outlined, size: 20),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null || _info != null) ...[
              const SizedBox(height: 12),
              Text(
                _error ?? _info!,
                style: text.bodyMedium?.copyWith(
                  color: _error != null ? theme.colorScheme.error : muted,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed:
                  _busy || _code.text.length < _length ? null : _confirm,
              child: _busy ? const _ButtonSpinner() : Text(tr('Confirm')),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy || _wait > 0 ? null : _resend,
              child: Text(
                _wait > 0
                    ? '${tr('Send a new code in')} $_wait s'
                    : tr('Send a new code'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
}
