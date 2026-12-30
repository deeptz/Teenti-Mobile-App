import '../models/models.dart';
import 'format.dart';

bool _has(String? s) => s != null && s.trim().isNotEmpty;

/// Everything on a receipt, in order. The receipt in the app and the printed
/// one are both made from this, so they always say the same.
///
/// The model is the receipt on teenti.com (`receipt_url`): change this only
/// together with that page. The TIN is always shown, VAT lines only when the
/// business is VAT-registered, VOIDED clearly at the top.
class ReceiptContent {
  ReceiptContent(Sale s, {required String paymentLabel})
      : voided = s.isVoided,
        voidedReason = _has(s.voidedReason) ? s.voidedReason!.trim() : null,
        business = s.business.name.toUpperCase(),
        shop = [
          if (_has(s.shop?.name)) s.shop!.name,
          if (_has(s.shop?.location)) s.shop!.location!,
        ].join(', '),
        tax = taxLines(s.business),
        details = [
          ('Receipt no', s.receiptNo),
          ('Date', fmtReceiptDate(s.createdAt)),
          if (_has(s.seller)) ('Served by', s.seller!),
          if (_has(s.customer.name)) ('Customer', s.customer.name!),
        ],
        items = [
          for (final i in s.items)
            (
              name: '${i.name}'
                  '${s.business.vatRegistered && i.vatExempt ? ' *' : ''}',
              total: moneyExact(i.lineTotal),
              details: '${qtyText(i.qty)} ${i.unit} × ${moneyExact(i.unitPrice)}',
            ),
        ],
        total = moneyExact(s.total),
        // What the total is made of; VAT is not added to it.
        vat = [
          if (s.business.vatRegistered) ...[
            ('VAT included (${qtyText(s.vatRate)}%)', moneyExact(s.vatTotal)),
            ('Amount without VAT', moneyExact(s.subtotal)),
          ],
        ],
        hasExempt =
            s.business.vatRegistered && s.items.any((i) => i.vatExempt),
        payment = [
          ('Paid by', paymentLabel),
          if (s.amountPaid != null) ('Amount paid', moneyExact(s.amountPaid!)),
          if (s.change != null) ('Change', moneyExact(s.change!)),
        ],
        note = _has(s.note) ? 'Note: ${s.note!.trim()}' : null,
        footer = _has(s.business.receiptFooter)
            ? s.business.receiptFooter!.trim()
            : 'Asante kwa kununua! · Thank you!';

  static const String voidedTitle = 'VOIDED';
  static const String title = 'SALES RECEIPT';
  static const String itemLabel = 'Item';
  static const String amountLabel = 'Amount';
  static const String totalLabel = 'TOTAL (TZS)';
  static const String exemptNote = '* VAT-exempt item';

  final bool voided;
  final String? voidedReason;
  final String business;

  /// The shop and where it is; can be empty.
  final String shop;
  final List<String> tax;

  /// (label, value)
  final List<(String, String)> details;
  final List<({String name, String total, String details})> items;
  final String total;
  final List<(String, String)> vat;
  final bool hasExempt;
  final List<(String, String)> payment;
  final String? note;
  final String footer;
}

/// Below the shop name on every receipt. The TIN line is always there, with a
/// dash when the business has none yet; the VRN only when there is one.
List<String> taxLines(Business b) => [
      'TIN: ${_has(b.tin) ? b.tin!.trim() : '-'}',
      if (_has(b.vrn)) 'VRN: ${b.vrn!.trim()}',
    ];
