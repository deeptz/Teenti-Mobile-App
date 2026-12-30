import '../models/models.dart';
import 'format.dart';

bool _has(String? s) => s != null && s.trim().isNotEmpty;

String _center(String t, int width) {
  if (t.length >= width) return t;
  return '${' ' * ((width - t.length) ~/ 2)}$t';
}

String _row(String left, String right, int width) {
  final gap = width - left.length - right.length;
  return gap >= 1 ? '$left${' ' * gap}$right' : '$left $right';
}

/// Below the shop name on every receipt. The TIN line is always there, with a
/// dash when the business has none yet; the VRN only when there is one.
List<String> taxLines(Business b) => [
      'TIN: ${_has(b.tin) ? b.tin!.trim() : '-'}',
      if (_has(b.vrn)) 'VRN: ${b.vrn!.trim()}',
    ];

/// Plain-text receipt for a 58 mm / 80 mm printer (40 characters wide).
///
/// Follows the API guide, except that the TIN is always shown: VAT lines only
/// when the business is VAT-registered, VOIDED clearly at the top.
String buildReceiptText(Sale s, {required String paymentLabel, int width = 40}) {
  final b = s.business;
  final line = '-' * width;
  final out = <String>[];

  if (s.isVoided) {
    out.add(_center('*** VOIDED ***', width));
    out.add('');
  }

  out.add(_center(titleCase(b.name), width));

  final shopName = titleCase(s.shop?.name ?? '');
  final shopLoc = s.shop?.location ?? '';
  final shopLine = [if (shopName.isNotEmpty) shopName, if (shopLoc.isNotEmpty) shopLoc]
      .join(' · ');
  if (shopLine.isNotEmpty) out.add(_center(shopLine, width));

  for (final t in taxLines(b)) {
    out.add(_center(t, width));
  }

  out.add(line);
  out.add('Receipt Details');
  out.add(_row('Receipt no.', s.receiptNo, width));
  out.add(_row('Date and time', fmtDateTime(s.createdAt), width));
  if (_has(s.seller)) out.add(_row('Served by', s.seller!, width));
  if (_has(s.customer.name)) {
    out.add(_row('Customer', s.customer.name!, width));
  }
  out.add(line);

  for (final i in s.items) {
    out.add(i.name);
    out.add(_row('  ${qtyText(i.qty)} x ${moneyExact(i.unitPrice)}',
        moneyExact(i.lineTotal), width));
  }
  out.add(line);

  out.add(_row('TOTAL', 'TZS ${moneyExact(s.total)}', width));
  // What the total is made of; VAT is not added to it.
  if (b.vatRegistered) {
    out.add(_row('VAT included (${qtyText(s.vatRate)}%)',
        moneyExact(s.vatTotal), width));
    out.add(_row('Amount without VAT', moneyExact(s.subtotal), width));
  }

  if (s.amountPaid != null) {
    out.add(_row(paymentLabel, moneyExact(s.amountPaid!), width));
    if (s.change != null) {
      out.add(_row('Change', moneyExact(s.change!), width));
    }
  } else {
    out.add(_row('Paid by', paymentLabel, width));
  }
  out.add(line);

  if (_has(b.receiptFooter)) out.add(_center(b.receiptFooter!, width));
  return out.join('\n');
}

/// The WhatsApp message from the API guide.
String buildWhatsAppMessage(Sale s) {
  final lines = <String>[
    'Asante kwa kununua ${titleCase(s.business.name)}!',
    'Risiti ${s.receiptNo} · TZS ${groupedInt(s.total)}',
    if (_has(s.receiptUrl)) s.receiptUrl!,
  ];
  return lines.join('\n');
}
