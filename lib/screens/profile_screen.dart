import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import '../widgets/settings_tile.dart';
import 'business_details_screen.dart';
import 'my_details_screen.dart';
import 'shops_screen.dart';

/// A main screen of the app: a tab, or a row on the profile page when the tabs
/// are full.
class AppScreen {
  const AppScreen(
    this.label,
    this.icon,
    this.page, {
    this.usesShop = false,
    this.details,
  });

  final String label;
  final IconData icon;
  final Widget page;
  final bool usesShop;

  /// What is inside, shown on the profile page.
  final String? details;
}

/// Opened from the profile icon: the account, the business with its shops
/// and the screens without a tab, and the app's preferences.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.screens = const []});

  /// The screens that have no tab of their own.
  final List<AppScreen> screens;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// Without a code, for as long as the server can't send one.
  Future<void> _changePassword(BuildContext context) async {
    HapticFeedback.selectionClick();
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    var busy = false;

    Widget field(
      BuildContext ctx,
      TextEditingController controller,
      IconData icon,
      String label, {
      String? help,
    }) {
      final text = Theme.of(ctx).textTheme;
      return TextField(
        controller: controller,
        obscureText: true,
        style: text.bodyMedium,
        decoration: InputDecoration(
          labelText: label,
          helperText: help,
          prefixIcon: Icon(icon, size: 20),
        ),
      );
    }

    await showAppBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Change password'),
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              field(ctx, current, Icons.lock_outline_rounded,
                  tr('Current password')),
              const SizedBox(height: 16),
              field(ctx, next, Icons.lock_reset_rounded, tr('New password'),
                  help: tr('At least 8 characters')),
              const SizedBox(height: 16),
              field(ctx, confirm, Icons.check_circle_outline_rounded,
                  tr('Repeat new password')),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: Theme.of(ctx)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => Navigator.pop(ctx),
                      child: Text(tr('Cancel')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              HapticFeedback.mediumImpact();
                              if (next.text.length < 8) {
                                setLocal(() => error =
                                    appState.language == 'sw'
                                        ? 'Nenosiri jipya linahitaji angalau herufi 8.'
                                        : 'The new password needs at least 8 characters.');
                                return;
                              }
                              if (next.text != confirm.text) {
                                setLocal(() => error =
                                    appState.language == 'sw'
                                        ? 'Manenosiri mapya hayafanani.'
                                        : 'The new passwords do not match.');
                                return;
                              }
                              setLocal(() {
                                busy = true;
                                error = null;
                              });
                              try {
                                await api.changePassword(
                                    current.text, next.text);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  toast(
                                    context,
                                    appState.language == 'sw'
                                        ? 'Nenosiri limebadilishwa.'
                                        : 'Password changed.',
                                  );
                                }
                              } catch (e) {
                                setLocal(() {
                                  busy = false;
                                  error = errorText(e);
                                });
                              }
                            },
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(tr('Save')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    HapticFeedback.selectionClick();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Sign out?')),
        content: Text(
          appState.cart.isEmpty
              ? tr('You will need your email and password to sign in again.')
              : tr('The items in the cart will be removed.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Sign out')),
          ),
        ],
      ),
    );
    if (yes != true) return;
    HapticFeedback.mediumImpact();
    await appState.signOut();
  }

  /// Who is signed in, with the password and sign out right below.
  Widget _accountCard(BuildContext context, Me me) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final u = me.user;
    final package = me.package;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SettingsTile(
            leading: CircleAvatar(
              radius: SettingsTile.leadingWidth / 2,
              backgroundColor: scheme.primary,
              child: Text(
                u.name.isNotEmpty ? u.name[0].toUpperCase() : 'T',
                style:
                    theme.textTheme.titleSmall?.copyWith(color: Colors.white),
              ),
            ),
            title: u.name,
            strong: true,
            subtitle: [u.email, if (u.shopName != null) titleCase(u.shopName!)].join('\n'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (u.roleLabel.isNotEmpty) Pill(u.roleLabel),
                if (me.canVerifyByEmail) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ],
            ),
            onTap: me.canVerifyByEmail
                ? () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const MyDetailsScreen(),
                    ));
                  }
                : null,
          ),
          // Only the owner can pay, so only the owner sees it.
          if (u.isOwner && package != null)
            SettingsTile(
              leading: const Icon(Icons.workspace_premium_rounded),
              title: tr('Subscription'),
              strong: true,
              subtitle: package.name ?? tr('No package chosen'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PackageStatusPill(package),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
              onTap: () => showSubscriptionSheet(context, package),
            ),
          SettingsTile(
            leading: const Icon(Icons.lock_outline_rounded),
            title: tr('Change password'),
            strong: true,
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
            onTap: () => me.canVerifyByEmail
                ? openChange(context, DetailChange.password)
                : _changePassword(context),
          ),
          SettingsTile(
            leading: const Icon(Icons.logout_rounded),
            title: tr('Sign out'),
            strong: true,
            color: scheme.error,
            onTap: () => _confirmSignOut(context),
          ),
        ],
      ),
    );
  }

  void _open(AppScreen screen) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(tr(screen.label))),
        body: screen.page,
      ),
    ));
  }

  /// The business, the screens that have no tab of their own, and its shops.
  Widget _businessCard(BuildContext context, Me me) {
    final scheme = Theme.of(context).colorScheme;
    final b = me.business;
    void openDetails() {
      HapticFeedback.selectionClick();
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const BusinessDetailsScreen(),
      ));
    }

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SettingsTile(
            leading: const Icon(Icons.storefront_rounded),
            title: titleCase(b.name),
            strong: true,
            subtitle: [
              if ((b.tin ?? '').isNotEmpty) 'TIN ${b.tin}',
              tr(b.vatRegistered ? 'VAT-registered' : 'Not VAT-registered'),
            ].join(' · '),
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
            onTap: openDetails,
          ),
          // The TIN is on every receipt; only the owner can add it.
          if (me.user.isOwner && (b.tin ?? '').trim().isEmpty)
            SettingsTile(
              leading: const Icon(Icons.error_outline_rounded),
              title: tr('Add your TIN'),
              strong: true,
              color: scheme.primary,
              subtitle: tr('Your receipts show no TIN'),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: openDetails,
            ),
          for (final s in widget.screens)
            SettingsTile(
              leading: Icon(s.icon),
              title: tr(s.label),
              strong: true,
              subtitle: s.details == null ? null : tr(s.details!),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: () => _open(s),
            ),
          if (appState.canPickShop || me.user.isOwner)
            SettingsTile(
              leading: const Icon(Icons.store_mall_directory_rounded),
              title: tr('Shops'),
              strong: true,
              subtitle: titleCase(appState.currentShop?.name ?? ''),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ShopsScreen(),
                ));
              },
            ),
        ],
      ),
    );
  }

  void _setLanguage(String lang) {
    HapticFeedback.selectionClick();
    appState.setLanguage(lang);
    toast(
      context,
      lang == 'sw'
          ? 'Lugha imebadilishwa kuwa Kiswahili'
          : 'Language set to English',
    );
  }

  /// One line for each setting, changed with one tap.
  Widget _preferencesCard(BuildContext context) {
    final theme = Theme.of(context);
    final dark = appState.themeMode == ThemeMode.dark;
    void setDark(bool on) {
      HapticFeedback.selectionClick();
      appState.setThemeMode(on ? ThemeMode.dark : ThemeMode.light);
    }

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          MergeSemantics(
            child: SettingsTile(
              leading: const Icon(Icons.palette_outlined),
              title: tr('App Theme'),
              strong: true,
              // Goes to the other mode; the icon shows the one in use.
              trailing: Semantics(
                value: tr(dark ? 'Dark' : 'Light'),
                child: Switch(
                  value: dark,
                  onChanged: setDark,
                  thumbIcon: WidgetStatePropertyAll(
                    Icon(
                      dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    ),
                  ),
                ),
              ),
              onTap: () => setDark(!dark),
            ),
          ),
          SettingsTile(
            leading: const Icon(Icons.translate_rounded),
            title: tr('Language'),
            strong: true,
            trailing: SegmentedButton<String>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                textStyle: theme.textTheme.bodyMedium,
                visualDensity: VisualDensity.compact,
                // The same outline as the theme switch above it.
                side: BorderSide(color: theme.colorScheme.outline, width: 2),
              ),
              segments: [
                ButtonSegment(
                  value: 'en',
                  icon: const ExcludeSemantics(child: Text('🇬🇧')),
                  label: const Text('EN'),
                  tooltip: tr('English'),
                ),
                ButtonSegment(
                  value: 'sw',
                  icon: const ExcludeSemantics(child: Text('🇹🇿')),
                  label: const Text('SW'),
                  tooltip: tr('Kiswahili'),
                ),
              ],
              selected: {appState.language},
              onSelectionChanged: (s) => _setLanguage(s.first),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        return Scaffold(
          appBar: AppBar(title: Text(tr('Profile'))),
          body: Column(
            children: [
              const PackageBar(showDueSoon: true),
              Expanded(
                child: ListView(
                  // The first section title brings its own space above.
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (me != null) ...[
                      SectionTitle(tr('My account')),
                      _accountCard(context, me),
                      SectionTitle(tr('Business')),
                      _businessCard(context, me),
                    ],
                    SectionTitle(tr('App Preferences')),
                    _preferencesCard(context),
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
