import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/i18n.dart';
import '../core/links.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import 'collections_screen.dart';
import 'home_shell_screen.dart';

/// The signed-in app. Puts [PackageScreen] on top of everything while the
/// business's package isn't paid, and takes it away when access is back.
///
/// The screens underneath stay open, so a sale in progress keeps its cart and
/// its Idempotency-Key.
class PackageGate extends StatefulWidget {
  const PackageGate({super.key});

  @override
  State<PackageGate> createState() => _PackageGateState();
}

class _PackageGateState extends State<PackageGate> {
  Route<void>? _route;

  /// Changes when access comes back, so the home screen loads again.
  int _visit = 0;

  @override
  void initState() {
    super.initState();
    appState.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sync();
      _popup();
    });
  }

  @override
  void dispose() {
    appState.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    if (!mounted) return;
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    final open = _route?.isActive ?? false;

    if (appState.packageBlocked && !open) {
      FocusManager.instance.primaryFocus?.unfocus();
      _route = MaterialPageRoute<void>(builder: (_) => const PackageScreen());
      nav.push(_route!);
    } else if (!appState.packageBlocked && _route != null) {
      final route = _route;
      _route = null;
      if (!open) return; // signing out already closed it
      nav.popUntil((r) => r == route); // Collections may be open above it
      nav.pop();
      var atHome = false;
      nav.popUntil((r) {
        atHome = r.isFirst;
        return true; // only looks at the top screen
      });
      if (atHome) setState(() => _visit++);
    }
  }

  /// Once after each sign-in, for the owner, in the free month or when late.
  void _popup() {
    if (!mounted || !appState.packagePopupDue) return;
    appState.packagePopupDue = false;
    final me = appState.me;
    final package = me?.package;
    if (me == null || package == null || !me.user.isOwner) return;
    if (!package.isFree && !package.isGrace) return;
    final text =
        packageWarning(package, DateTime.now(), lang: appState.language);
    if (text != null) showPackagePopup(context, text);
  }

  @override
  Widget build(BuildContext context) => HomeShell(key: ValueKey(_visit));
}

/// Shown to everyone in a business whose package isn't paid. Only the owner
/// can pay, on the website.
class PackageScreen extends StatefulWidget {
  const PackageScreen({super.key});

  @override
  State<PackageScreen> createState() => _PackageScreenState();
}

class _PackageScreenState extends State<PackageScreen> {
  static const _defaultMessage =
      "The Teenti package for this business isn't paid. The business owner can pay at teenti.com/billing.";

  bool _busy = false;
  String? _result;

  Future<void> _tryAgain() async {
    HapticFeedback.selectionClick();
    setState(() {
      _busy = true;
      _result = null;
    });
    String? result;
    try {
      // When access is back, PackageGate closes this screen.
      final open = await appState.recheckPackage();
      if (!open) result = tr('The package is still not paid.');
    } catch (e) {
      result = errorText(e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  Future<void> _signOut() async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    await appState.signOut();
  }

  void _openCollections() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(tr('Collections'))),
        body: const CollectionsScreen(),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false, // the screens underneath can't be used yet
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final me = appState.me;
          if (me == null) return const Scaffold(body: Spinner());
          final ended = me.package?.isEnded ?? false;

          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.workspace_premium_rounded,
                          size: 64,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          tr(ended && me.user.isOwner
                              ? 'Your package has ended'
                              : 'Package not paid'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          appState.packageMessage ?? _defaultMessage,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        if (ended) ...[
                          const SizedBox(height: 12),
                          Text(
                            tr('Nothing has been deleted. Everything opens again as soon as the package is paid.'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        if (me.user.isOwner) ...[
                          FilledButton.icon(
                            onPressed: () => openWebPage(context, webBillingUrl),
                            icon: const Icon(Icons.launch_rounded, size: 18),
                            label: Text(tr('Pay now')),
                          ),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton(
                          onPressed: _busy ? null : _tryAgain,
                          child: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(tr('Try again')),
                        ),
                        if (_result != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _result!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        // Collections stay open after a package ended, but
                        // not for a business that never paid.
                        if (ended && me.can('collections.view')) ...[
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _openCollections,
                            child: Text(tr('Open Collections')),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _busy ? null : _signOut,
                          child: Text(tr('Sign out')),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${me.user.email} · ${me.business.name}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
