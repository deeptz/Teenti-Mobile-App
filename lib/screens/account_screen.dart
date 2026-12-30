import 'package:flutter/material.dart';
 import 'package:flutter/services.dart';

import '../core/links.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// Who is signed in, change password (POST /me/password) and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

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
                style: Theme.of(context).textTheme.bodyMedium,
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: next,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (at least 8 characters)',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                style: Theme.of(context).textTheme.bodyMedium,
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
    final me = appState.me!;
    final u = me.user;
    final b = me.business;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.person_rounded,
                    size: 30,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        u.email,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Pill(u.roleLabel),
                          if (u.shopName != null) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                u.shopName!,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.secondaryContainer,
              child: Icon(
                Icons.storefront_rounded,
                color: theme.colorScheme.secondary,
              ),
            ),
            title: Text(
              b.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text([
              if ((b.tin ?? '').isNotEmpty) 'TIN ${b.tin}',
              b.vatRegistered
                  ? 'VAT-registered (${b.vatRate.toStringAsFixed(b.vatRate % 1 == 0 ? 0 : 1)}%)'
                  : 'Not VAT-registered',
            ].join(' · ')),
          ),
        ),
        const SizedBox(height: 16),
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
  }
}
