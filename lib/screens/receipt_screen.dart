import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/links.dart';
import '../core/receipt_content.dart';
import '../core/receipt_printer.dart';
import '../core/theme.dart';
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
          ReceiptContent(_sale, paymentLabel: _paymentLabel));
      unawaited(_tell('print'));
    } catch (_) {
      if (mounted) toast(context, 'Could not open the printer. Try again.');
    }
  }

  /// Opens the phone's own share menu with the receipt as a PDF file.
  ///
  /// Not reported with [_tell]: the server only knows "print" and "whatsapp",
  /// and the phone doesn't say which app was chosen.
  Future<void> _share() async {
    HapticFeedback.lightImpact();
    setState(() => _busy = true); // a second tap would open the menu twice
    try {
      await ReceiptPrinter.share(
        ReceiptContent(_sale, paymentLabel: _paymentLabel),
        fileName: 'Teenti_Receipt_${_sale.receiptNo}.pdf',
      );
    } catch (_) {
      if (mounted) toast(context, 'Could not share the receipt. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Tells Teenti the receipt was printed (for the owner's activity log).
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
    final bold = theme.textTheme.titleMedium;
    // The printed receipt is made from the same content.
    final r = ReceiptContent(s, paymentLabel: _paymentLabel);

    // The fonts and sizes of the receipt on teenti.com.
    final body = theme.textTheme.bodySmall
        ?.copyWith(fontFamily: 'GeistMono', height: 1.6);
    final header =
        theme.textTheme.labelMedium?.copyWith(fontFamily: 'GeistMono');
    final total = theme.textTheme.titleSmall?.tabular
        .copyWith(fontFamily: 'Geist');

    Widget center(String text, TextStyle? style) =>
        Text(text, textAlign: TextAlign.center, style: style);

    // The value ends at the right edge, also when it needs more lines. The
    // label only wraps with very large system text.
    Widget row(String label, String value) => LayoutBuilder(
          builder: (_, box) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
                child: Text(label, style: body),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(value, textAlign: TextAlign.end, style: body),
              ),
            ],
          ),
        );

    // The amount stays on one line; a long name goes on to the next line.
    Widget amountRow(String label, String amount, TextStyle? style) =>
        LayoutBuilder(
          builder: (_, box) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: style)),
              const SizedBox(width: 12),
              // Shrinks to fit with very large system text.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.65),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(amount, style: style),
                ),
              ),
            ],
          ),
        );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            b.vatRegistered ? 'VAT Receipt' : 'Receipt',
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
                        center(
                          r.business,
                          theme.textTheme.titleMedium
                              ?.copyWith(fontFamily: 'Geist'),
                        ),
                        if (r.shop.isNotEmpty) center(r.shop, body),
                        // Always there, also when the business has no TIN yet.
                        for (final line in r.tax) center(line, body),
                        const SizedBox(height: 8),
                        center(
                          ReceiptContent.title,
                          theme.textTheme.titleSmall?.copyWith(
                            fontFamily: 'Geist',
                            letterSpacing: 1.4,
                          ),
                        ),
                        const DashedLine(),
                        for (final (label, value) in r.details)
                          row(label, value),
                        const DashedLine(),
                        amountRow(ReceiptContent.itemLabel,
                            ReceiptContent.amountLabel, header),
                        for (final i in r.items) ...[
                          const SizedBox(height: 4),
                          amountRow(i.name, i.total, body),
                          Text(
                            i.details,
                            style: body?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const DashedLine(),
                        amountRow(ReceiptContent.totalLabel, r.total, total),
                        for (final (label, value) in r.vat) row(label, value),
                        for (final (label, value) in r.payment)
                          row(label, value),
                        if (r.hasExempt)
                          Text(ReceiptContent.exemptNote, style: body),
                        if (r.note != null) Text(r.note!, style: body),
                        const DashedLine(),
                        center(r.footer, body),
                      ],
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
                        icon: const Icon(Icons.share_rounded),
                        label: const Text('Share'),
                        onPressed: _busy ? null : _share,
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
