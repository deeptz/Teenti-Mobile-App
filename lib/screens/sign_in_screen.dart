import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/links.dart';
import '../services/app_state.dart';
import 'forgot_password_screen.dart';

/// People sign in with the same email and password they use on teenti.com.
/// The app cannot create accounts: owners add staff on the website (Team page).
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String? _error;
  String? _errorCode;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _errorCode = null;
    });
    try {
      await appState.signIn(_email.text.trim(), _password.text);
      // Success: the app switches to the home screen by itself.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message; // written for people: show as it is
        _errorCode = e.code;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A message left by the app (for example "Your session has ended").
    final message = _error ?? appState.notice;
    final code = _error != null ? _errorCode : appState.noticeCode;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TEENTI · MAUZO',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: theme.colorScheme.primary)),
                    const SizedBox(height: 8),
                    Text('Every sale, every shop, counted.',
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'Record sales, keep stock right, print VAT receipts and '
                          'see your real profit, across all your shops.',
                    ),
                    const SizedBox(height: 32),
                    Text('Sign in', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    const Text(
                        'Owners, managers and sales staff all sign in here.'),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _hide,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(_hide
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter your password' : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordScreen(
                                initialEmail: _email.text.trim()),
                          ),
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    if (message != null) ...[
                      Text(message,
                          style: TextStyle(color: theme.colorScheme.error)),
                      if (code == 'terms_not_accepted')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: OutlinedButton(
                            onPressed: () => openUrl(webSignInUrl),
                            child: const Text('Open teenti.com to accept'),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Sign in'),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('New to Teenti?'),
                        TextButton(
                          onPressed: () => openUrl(webSignUpUrl),
                          child: const Text('Create a business account'),
                        ),
                      ],
                    ),
                    const Text(
                      'Staff accounts are created by the business owner on '
                          'teenti.com (Team page).',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
