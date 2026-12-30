import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/links.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import '../widgets/settings_tile.dart';

/// The shops of the business: the one in use, for those who may change it, and
/// adding a shop. Shops are added on the website, and only by the owner.
class ShopsScreen extends StatelessWidget {
  const ShopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        final current = appState.currentShop?.id;
        return Scaffold(
          appBar: AppBar(title: Text(tr('Shops'))),
          body: me == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final s in me.shops)
                            SettingsTile(
                              leading: Icon(
                                s.id == current
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: s.id == current ? scheme.primary : null,
                              ),
                              title: titleCase(s.name),
                              subtitle: (s.location ?? '').isEmpty
                                  ? tr('Shop branch')
                                  : s.location,
                              trailing: s.id == current
                                  ? Pill(tr('Active Shop'))
                                  : null,
                              onTap: s.id == current || !appState.canPickShop
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      appState.selectShop(s);
                                      toast(context,
                                          'Tracking switched to ${titleCase(s.name)}');
                                    },
                            ),
                        ],
                      ),
                    ),
                    if (me.user.isOwner) ...[
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        color: scheme.surfaceContainerLow,
                        clipBehavior: Clip.antiAlias,
                        child: SettingsTile(
                          leading: const Icon(Icons.add_business_rounded),
                          title: tr('Add Shop Branch'),
                          subtitle: tr('Opens teenti.com'),
                          trailing: const Icon(Icons.launch_rounded, size: 20),
                          onTap: () => openWebPage(context, webSignInUrl),
                        ),
                      ),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
