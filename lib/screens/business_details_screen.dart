import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/links.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import '../widgets/settings_tile.dart';

/// What is printed on the receipts and used for VAT. Read only: the owner
/// changes it on the website, and the app gets it when it is opened again.
/// Editing here needs docs/business-details-api.md on the server.
class BusinessDetailsScreen extends StatelessWidget {
  const BusinessDetailsScreen({super.key});

  Widget _card(BuildContext context, List<Widget> rows) => Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      );

  Widget _row(IconData icon, String title, String? value) => SettingsTile(
        leading: Icon(icon),
        title: title,
        subtitle: (value ?? '').trim().isEmpty ? tr('Not added') : value,
      );

  String _vat(Business b) => !b.vatRegistered
      ? tr('Not VAT-registered')
      : [
          tr('VAT-registered'),
          '${qtyText(b.vatRate)}%',
          tr(b.pricesIncludeVat
              ? 'Prices include VAT'
              : 'VAT is added to the prices'),
        ].join(' · ');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        final b = me?.business;
        return Scaffold(
          appBar: AppBar(title: Text(tr('Business details'))),
          body: me == null || b == null
              ? const SizedBox.shrink()
              : ListView(
                  // The first section title brings its own space above.
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    SectionTitle(tr('Contacts')),
                    _card(context, [
                      _row(Icons.storefront_rounded, tr('Name'),
                          titleCase(b.name)),
                      _row(Icons.place_outlined, tr('Address'), b.address),
                      _row(Icons.phone_iphone_rounded, tr('Phone number'),
                          b.phone),
                      _row(Icons.mail_outline_rounded, tr('Email'), b.email),
                    ]),
                    SectionTitle(tr('Tax and receipts')),
                    _card(context, [
                      _row(Icons.percent_rounded, tr('VAT'), _vat(b)),
                      _row(Icons.badge_outlined, 'TIN', b.tin),
                      _row(Icons.verified_outlined, 'VRN', b.vrn),
                      _row(Icons.receipt_long_rounded, tr('Receipt footer'),
                          b.receiptFooter),
                    ]),
                    if (me.user.isOwner) ...[
                      const SizedBox(height: 24),
                      _card(context, [
                        SettingsTile(
                          leading: const Icon(Icons.edit_outlined),
                          title: tr('Edit business details'),
                          strong: true,
                          subtitle: tr('Opens teenti.com'),
                          trailing: const Icon(Icons.launch_rounded, size: 20),
                          onTap: () => openWebPage(context, webBusinessUrl),
                        ),
                      ]),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
