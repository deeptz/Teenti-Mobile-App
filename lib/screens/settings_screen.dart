import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/links.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// App Settings: Theme mode, Language, Password Change, Web Links & Sign Out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
                'Change Password',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: next,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (at least 8 characters)',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Repeat new password',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded),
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
                      child: const Text('Cancel'),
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
                                    'The new password needs at least 8 characters.');
                                return;
                              }
                              if (next.text != confirm.text) {
                                setLocal(() =>
                                    error = 'The new passwords do not match.');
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
                                  toast(context, 'Password changed.');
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
                          : const Text('Change'),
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

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionTitle('App Preferences'),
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
                          'App Theme',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_outlined),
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
                          'Language',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'en',
                          label: Text('English'),
                          icon: Icon(Icons.language_rounded),
                        ),
                        ButtonSegment(
                          value: 'sw',
                          label: Text('Kiswahili'),
                          icon: Icon(Icons.language_rounded),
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
            const SectionTitle('Security & Administration'),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: const Text('Change password'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _changePassword(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.open_in_browser_rounded),
                    title: const Text('Team, shops, VAT and receipt settings'),
                    subtitle: const Text('These are on teenti.com'),
                    trailing: const Icon(Icons.launch_rounded, size: 18),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      openUrl(webSignInUrl);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      'Sign out',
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
