import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/links.dart';
import '../core/receipt_printer.dart';
import '../core/receipt_text.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// Goes back to the main screen and opens the receipt on top of it.
void showReceiptAfterSale(NavigatorState nav, Sale sale) {
  nav.popUntil((r) => r.isFirst);
  nav.push(MaterialPageRoute<void>(builder: (_) => ReceiptScreen(sale: sale)));
}

/// A sale ready to print or send. Pops with `true` if the sale was changed
/// (voided), so the list behind it can refresh.
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.sale});

  final Sale sale;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late Sale _sale = widget.sale;
  bool _changed = false;
  bool _busy = false;

  String get _paymentLabel =>
      appState.me?.paymentLabel(_sale.paymentMethod) ?? _sale.paymentMethod;

  Future<void> _print() async {
    HapticFeedback.lightImpact();
    try {
      await ReceiptPrinter.print(
          buildReceiptText(_sale, paymentLabel: _paymentLabel));
      unawaited(_tell('print'));
    } catch (_) {
      if (mounted) toast(context, 'Could not open the printer. Try again.');
    }
  }

  Future<void> _whatsApp() async {
    HapticFeedback.lightImpact();
    final controller = TextEditingController(text: _sale.customer.phone ?? '');
    final number = await showAppBottomSheet<String>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Send by WhatsApp',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: controller,
              keyboardType: TextInputType.phone,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: "Customer's phone number",
                hintText: '0712 345 678',
                prefixIcon: Icon(Icons.phone_rounded),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Open WhatsApp'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(ctx, controller.text);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (number == null || digitsOnly(number).isEmpty) return;

    final url = 'https://wa.me/${toInternational(number)}'
        '?text=${Uri.encodeComponent(buildWhatsAppMessage(_sale))}';
    final opened = await openUrl(url);
    if (!mounted) return;
    if (opened) {
      unawaited(_tell('whatsapp'));
    } else {
      toast(context, 'Could not open WhatsApp.');
    }
  }

  /// Tells Teenti the receipt was printed / sent (for the owner's activity log).
  Future<void> _tell(String channel) async {
    try {
      await api.markShared(_sale.id, channel);
    } catch (_) {}
  }

  Future<void> _void() async {
    HapticFeedback.mediumImpact();
    final reason = TextEditingController();
    final ok = await showAppBottomSheet<bool>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: theme.colorScheme.error, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    'Void ${_sale.receiptNo}?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'The sale stays on record, marked voided. Its stock goes back to the shop and the owner is told.',
              ),
              const SizedBox(height: 16),
              TextField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: reason,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Reason for voiding',
                  hintText: 'e.g. Returned goods / cashier error',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep sale'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        foregroundColor: theme.colorScheme.onError,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(ctx, true);
                      },
                      child: const Text('Void sale'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (ok != true) return;
    if (reason.text.trim().isEmpty) {
      if (mounted) toast(context, 'Please write a reason.');
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = await api.voidSale(_sale.id, reason.text.trim());
      if (!mounted) return;
      setState(() {
        _sale = updated;
        _changed = true;
      });
      unawaited(appState.loadProducts()); // stock went back to the shop
      toast(context, 'Sale voided.');
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _sale;
    final b = s.business;
    final bold =
        theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
    final hasExempt = b.vatRegistered && s.items.any((i) => i.vatExempt);

    Widget row(String a, String c, {TextStyle? style}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(a, style: style)),
              const SizedBox(width: 8),
              Text(
                c,
                style: (style ?? theme.textTheme.bodyMedium)?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );

    final shopLine = [
      if (s.shop != null) s.shop!.name,
      if ((s.shop?.location ?? '').isNotEmpty) s.shop!.location!,
    ].join(' · ');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            b.vatRegistered ? 'VAT Receipt' : 'Receipt',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  if (s.isVoided)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'VOIDED',
                            style: bold?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          if ((s.voidedReason ?? '').isNotEmpty)
                            Text(
                              s.voidedReason!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                        ],
                      ),
                    ),
                  PaperReceiptContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          b.name,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (shopLine.isNotEmpty)
                          Text(
                            shopLine,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if ((b.tin ?? '').isNotEmpty ||
                            (b.vrn ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              [
                                if ((b.tin ?? '').isNotEmpty) 'TIN ${b.tin}',
                                if ((b.vrn ?? '').isNotEmpty) 'VRN ${b.vrn}',
                              ].join('   '),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const Divider(height: 28),
                        row('Receipt ${s.receiptNo}', fmtDateTime(s.createdAt)),
                        if ((s.seller ?? '').isNotEmpty)
                          row('Served by', s.seller!),
                        if ((s.customer.name ?? '').isNotEmpty)
                          row('Customer', s.customer.name!),
                        const Divider(height: 28),
                        for (final i in s.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                row(
                                  '${i.name}${b.vatRegistered && i.vatExempt ? ' *' : ''}',
                                  money(i.lineTotal),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${qtyText(i.qty)} ${i.unit} × ${money(i.unitPrice)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 28),
                        if (b.vatRegistered) ...[
                          row('Subtotal (excl. VAT)', money(s.subtotal)),
                          row('VAT ${qtyText(s.vatRate)}%', money(s.vatTotal)),
                          const SizedBox(height: 4),
                        ],
                        row(
                          'TOTAL',
                          money(s.total),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (hasExempt) ...[
                          const SizedBox(height: 4),
                          Text(
                            '* VAT-exempt item',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        const Divider(height: 28),
                        row('Paid by', _paymentLabel),
                        if (s.amountPaid != null)
                          row('Amount paid', money(s.amountPaid!)),
                        if (s.change != null) row('Change', money(s.change!)),
                        if ((s.note ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Note: ${s.note}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if ((b.receiptFooter ?? '').isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            b.receiptFooter!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (appState.can('costs.view') && s.profit != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Profit on this sale: ${money(s.profit!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        bottomSheet: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.print_rounded),
                        label: const Text('Print'),
                        onPressed: _busy ? null : _print,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.send_rounded),
                        label: const Text('WhatsApp'),
                        onPressed: _busy ? null : _whatsApp,
                      ),
                    ),
                  ],
                ),
                if ((s.receiptUrl ?? '').isNotEmpty ||
                    (appState.can('sales.void') && !s.isVoided)) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if ((s.receiptUrl ?? '').isNotEmpty)
                        TextButton(
                          onPressed: () => openUrl(s.receiptUrl!),
                          child: const Text('Open receipt page'),
                        ),
                      if (appState.can('sales.void') && !s.isVoided) ...[
                        if ((s.receiptUrl ?? '').isNotEmpty)
                          const Text(' · ',
                              style: TextStyle(color: Colors.grey)),
                        TextButton(
                          onPressed: _busy ? null : _void,
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                          child: const Text('Void this sale'),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
