import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/links.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'check_email_screen.dart';
import 'forgot_password_screen.dart';

/// Creates a business and its owner (POST /auth/sign-up). Staff don't sign up:
/// the owner adds them on the website.
///
/// Pops with an email address when the person should sign in with it.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _name = TextEditingController();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _shop = TextEditingController();
  final _location = TextEditingController();

  List<PackageOffer>? _packages;
  String? _packagesError;

  /// The server doesn't have in-app sign-up (404): use the website's form.
  bool _useWebsite = false;

  String? _package;
  bool _terms = false; // never ticked in advance
  bool _hide = true;
  bool _busy = false;
  String? _error;
  String? _errorCode;

  /// The email of a sign-up that got no clear answer: the account may exist.
  String? _unsureEmail;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  @override
  void dispose() {
    for (final c in [_business, _name, _email, _password, _shop, _location]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPackages() async {
    setState(() => _packagesError = null);
    try {
      final list = await api.packages();
      if (!mounted) return;
      setState(() {
        if (list.isEmpty) {
          _packagesError = 'Something went wrong. Please try again.';
        } else {
          _packages = list;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.status == 404) {
          _useWebsite = true;
        } else {
          _packagesError = e.message;
        }
      });
    }
  }

  void _fail(String message, [String? code]) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
      _errorCode = code;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final valid = _form.currentState!.validate();
    if (!valid) return _fail(tr('Check the fields marked in red.'));
    if (_package == null) return _fail(tr('Choose a package.'));
    if (!_terms) {
      return _fail(tr('Accept the Terms and Privacy Policy to continue.'));
    }

    HapticFeedback.mediumImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _errorCode = null;
    });

    final email = _email.text.trim();
    final password = _password.text;
    try {
      final result = await api.signUp(
        businessName: _business.text.trim(),
        name: _name.text.trim(),
        email: email,
        password: password,
        package: _package!,
        shopName: _shop.text.trim(),
        shopLocation: _location.text.trim(),
      );
      _unsureEmail = null;
      if (result.confirmationRequired) {
        await _checkEmail(email, password, result.message);
      } else {
        await _signIn(email, password);
      }
    } on ApiException catch (e) {
      if (e.code == 'email_in_use' && _unsureEmail == email) {
        // An earlier try got no reply. Signing in shows if it worked.
        await _signIn(email, password, inUse: e);
        return;
      }
      if (e.isOffline || e.status >= 500) _unsureEmail = email;
      _fail(e.message, e.code);
    }
  }

  /// The account exists: sign in, or wait for the email to be confirmed.
  Future<void> _signIn(String email, String password,
      {ApiException? inUse}) async {
    try {
      await appState.signIn(email, password);
      // Success: the app closes this screen and shows the home screen.
    } on ApiException catch (e) {
      if (e.code == 'email_not_verified') {
        await _checkEmail(email, password, e.message);
      } else if (inUse != null) {
        final e2 = e.isOffline ? e : inUse;
        _fail(e2.message, e2.code);
      } else if (mounted) {
        Navigator.of(context).pop(email);
      }
    }
  }

  Future<void> _checkEmail(
      String email, String password, String message) async {
    if (!mounted) return;
    setState(() => _busy = false);
    // "Wrong email?" comes back here, with the form still filled in.
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CheckEmailScreen(
          email: email, password: password, message: message),
    ));
  }

  Future<void> _openPage(String url) async {
    HapticFeedback.selectionClick();
    final ok = await openInApp(url);
    if (!ok && mounted) {
      toast(context, tr('Could not open the browser. Go to teenti.com.'));
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final sw = appState.language == 'sw';
        final Widget body;
        if (_useWebsite) {
          body = _websiteView(context);
        } else if (_packagesError != null) {
          body = ErrorView(message: _packagesError!, onRetry: _loadPackages);
        } else if (_packages == null) {
          body = const Spinner();
        } else {
          body = _formView(context, _packages!);
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Create account')),
            actions: [
              TextButton(
                onPressed: () => appState.setLanguage(sw ? 'en' : 'sw'),
                child: Text(sw ? 'English' : 'Kiswahili'),
              ),
            ],
          ),
          body: SafeArea(child: body),
        );
      },
    );
  }

  Widget _websiteView(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.storefront_rounded,
                  size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                tr('Create your business on the Teenti page. Then open the confirmation link in your email, and sign in here.'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => _openPage(webSignUpUrl),
                child: Text(tr('Open the sign-up page')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr('Back to sign in')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? tr('Fill this in') : null;

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    String? autofill,
    TextCapitalization caps = TextCapitalization.words,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          style: Theme.of(context).textTheme.bodyMedium,
          controller: c,
          enabled: !_busy,
          keyboardType: keyboard,
          textCapitalization: caps,
          textInputAction: TextInputAction.next,
          autofillHints: autofill == null ? null : [autofill],
          inputFormatters: [
            if (keyboard == null) LengthLimitingTextInputFormatter(120),
          ],
          decoration: InputDecoration(
            labelText: tr(label),
            prefixIcon: Icon(icon),
          ),
          validator: validator,
        ),
      );

  Widget _formView(BuildContext context, List<PackageOffer> packages) {
    final theme = Theme.of(context);
    final muted = TextStyle(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('For business owners. Staff don\'t sign up: the owner adds them.'),
                  style: muted,
                ),
                SectionTitle(tr('Your business')),
                _field(_business, 'Business name', Icons.storefront_rounded,
                    validator: _required),
                _field(_name, 'Your name', Icons.person_outline_rounded,
                    validator: _required, autofill: AutofillHints.name),
                _field(_email, 'Email', Icons.email_outlined,
                    keyboard: TextInputType.emailAddress,
                    autofill: AutofillHints.email,
                    caps: TextCapitalization.none,
                    validator: (v) =>
                        RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim())
                            ? null
                            : tr('Enter a valid email')),
                TextFormField(
                  style: Theme.of(context).textTheme.bodyMedium,
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _hide,
                  autofillHints: const [AutofillHints.newPassword],
                  inputFormatters: [LengthLimitingTextInputFormatter(200)],
                  decoration: InputDecoration(
                    labelText: tr('Password'),
                    helperText: tr('Use at least 8 characters'),
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  validator: (v) => (v ?? '').length < 8
                      ? tr('Use at least 8 characters')
                      : null,
                ),
                SectionTitle(tr('First shop (optional)')),
                _field(_shop, 'Shop Name', Icons.store_mall_directory_outlined),
                _field(_location, 'Location (optional)',
                    Icons.location_on_outlined),
                SectionTitle(tr('Choose a package')),
                Text(
                  tr('There is no free trial: you pay for the package before you start. You can still choose another one when you pay.'),
                  style: muted,
                ),
                const SizedBox(height: 12),
                for (final p in packages) _packageTile(context, p),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _terms,
                  onChanged:
                      _busy ? null : (v) => setState(() => _terms = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    tr('I accept the Terms and Conditions and the Privacy Policy'),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => _openPage(webTermsUrl),
                      child: Text(tr('Read the Terms')),
                    ),
                    TextButton(
                      onPressed: () => _openPage(webPrivacyUrl),
                      child: Text(tr('Read the Privacy Policy')),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_errorCode == 'email_in_use')
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(context).pop(_email.text.trim()),
                          child: Text(tr('Sign in')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ForgotPasswordScreen(
                                  initialEmail: _email.text.trim()),
                            ),
                          ),
                          child: Text(tr('Forgot password?')),
                        ),
                      ],
                    ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(tr('Create account')),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _openPage(webSignUpUrl),
                  child: Text(
                    tr('Only need the Payment APIs? Sign up on teenti.com'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _packageTile(BuildContext context, PackageOffer p) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _package == p.id;
    final sw = appState.language == 'sw';
    final limits = sw
        ? 'Maduka ${p.shops} · Watumiaji ${p.logins}, pamoja na wewe'
        : '${p.shops} ${p.shops == 1 ? 'shop' : 'shops'} · ${p.logins} logins, including you';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.4)
              : Theme.of(context).cardTheme.color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _busy
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() => _package = p.id);
                  },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? scheme.primary : scheme.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          '${p.currency} ${groupedInt(p.pricePerMonth)} ${tr('per month')}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(limits, style: const TextStyle(fontSize: 13)),
                        if (p.description.isNotEmpty)
                          Text(
                            p.description,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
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
