import 'package:flutter/material.dart';

import '../core/links.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// Who is signed in, change password (POST /me/password) and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Change password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration:
                  const InputDecoration(labelText: 'Current password'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'New password (at least 8 characters)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: confirm,
                  obscureText: true,
                  decoration:
                  const InputDecoration(labelText: 'Repeat new password'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
              onPressed: busy
                  ? null
                  : () async {
                if (next.text.length < 8) {
                  setLocal(() =>
                  error = 'The new password needs at least 8 characters.');
                  return;
                }
                if (next.text != confirm.text) {
                  setLocal(() => error = 'The new passwords do not match.');
                  return;
                }
                setLocal(() {
                  busy = true;
                  error = null;
                });
                try {
                  await api.changePassword(current.text, next.text);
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
              child: const Text('Change'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final u = me.user;
    final b = me.business;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(u.name),
            subtitle: Text('${u.email}\n${u.roleLabel}'
                '${u.shopName != null ? ' · ${u.shopName}' : ''}'),
            isThreeLine: true,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(b.name),
            subtitle: Text([
              if ((b.tin ?? '').isNotEmpty) 'TIN ${b.tin}',
              b.vatRegistered
                  ? 'VAT-registered (${b.vatRate.toStringAsFixed(b.vatRate % 1 == 0 ? 0 : 1)}%)'
                  : 'Not VAT-registered',
            ].join(' · ')),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.lock_outline),
          title: const Text('Change password'),
          onTap: () => _changePassword(context),
        ),
        ListTile(
          leading: const Icon(Icons.open_in_browser),
          title: const Text('Team, shops, VAT and receipt settings'),
          subtitle: const Text('These are on teenti.com'),
          onTap: () => openUrl(webSignInUrl),
        ),
        ListTile(
          leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
          title: const Text('Sign out'),
          onTap: appState.signOut,
        ),
      ],
    );
  }
}
