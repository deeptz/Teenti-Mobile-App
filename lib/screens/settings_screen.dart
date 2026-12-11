import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/i18n.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// App Settings: Theme mode, Language switcher, Shops Management, Password Change & Sign Out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _addShop(BuildContext context) async {
    HapticFeedback.selectionClick();
    final name = TextEditingController();
    final location = TextEditingController();
    String? error;
    var busy = false;

    await showAppBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Add Shop Branch'),
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: tr('Shop Name'),
                  hintText: 'e.g. Mwenge Branch',
                  prefixIcon: const Icon(Icons.storefront_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: location,
                decoration: InputDecoration(
                  labelText: tr('Location (optional)'),
                  hintText: 'e.g. Dar es Salaam',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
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
                              if (name.text.trim().isEmpty) {
                                setLocal(() => error =
                                    appState.language == 'sw'
                                        ? 'Weka jina la duka'
                                        : 'Enter a shop name.');
                                return;
                              }
                              setLocal(() {
                                busy = true;
                                error = null;
                              });
                              try {
                                await appState.addShop(name.text.trim());
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  toast(
                                    context,
                                    appState.language == 'sw'
                                        ? 'Duka jipya limeongezwa.'
                                        : 'New shop added.',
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

  Future<void> _changePassword(BuildContext context) async {
    HapticFeedback.selectionClick();
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    var busy = false;

    await showAppBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Change password'),
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: current,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr('Current password'),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: next,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr('New password (at least 8 characters)'),
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr('Repeat new password'),
                  prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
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
                                        ? 'Nenosiri jipya linahitaji angalau tarakimu 8.'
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final me = appState.me;
    final currentShop = appState.currentShop;

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionTitle(tr('App Preferences')),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.palette_outlined),
                        const SizedBox(width: 10),
                        Text(
                          tr('App Theme'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(tr('Light')),
                          icon: const Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(tr('Dark')),
                          icon: const Icon(Icons.dark_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(tr('System')),
                          icon: const Icon(Icons.brightness_auto_outlined),
                        ),
                      ],
                      selected: {appState.themeMode},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        appState.setThemeMode(s.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.translate_rounded),
                        const SizedBox(width: 10),
                        Text(
                          tr('Language'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'en',
                          label: Text(tr('English')),
                          icon: const Icon(Icons.language_rounded),
                        ),
                        ButtonSegment(
                          value: 'sw',
                          label: Text(tr('Kiswahili')),
                          icon: const Icon(Icons.language_rounded),
                        ),
                      ],
                      selected: {appState.language},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        appState.setLanguage(s.first);
                        toast(
                          context,
                          s.first == 'sw'
                              ? 'Lugha imebadilishwa kuwa Kiswahili'
                              : 'Language set to English',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (me != null) ...[
              SectionTitle(tr('Shops & Locations')),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                child: Column(
                  children: [
                    for (final s in me.shops) ...[
                      ListTile(
                        leading: Icon(
                          currentShop?.id == s.id
                              ? Icons.check_circle_rounded
                              : Icons.storefront_rounded,
                          color: currentShop?.id == s.id
                              ? theme.colorScheme.primary
                              : Colors.grey,
                        ),
                        title: Text(
                          s.name,
                          style: TextStyle(
                            fontWeight: currentShop?.id == s.id
                                ? FontWeight.bold
                                : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          (s.location ?? '').isNotEmpty
                              ? s.location!
                              : (appState.language == 'sw'
                                  ? 'Duka la biashara'
                                  : 'Shop branch'),
                        ),
                        trailing: currentShop?.id == s.id
                            ? Pill(tr('Active Shop'))
                            : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          appState.selectShop(s);
                          toast(
                            context,
                            appState.language == 'sw'
                                ? 'Umechagua duka la ${s.name}'
                                : 'Selected ${s.name}',
                          );
                        },
                      ),
                      if (s != me.shops.last) const Divider(height: 1),
                    ],
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.add_business_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        tr('Add Shop Branch'),
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _addShop(context),
                    ),
                  ],
                ),
              ),
            ],
            SectionTitle(tr('Security & Administration')),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: Text(tr('Change password')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _changePassword(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      tr('Sign out'),
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      appState.signOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
