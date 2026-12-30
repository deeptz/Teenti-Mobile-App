import 'package:flutter_test/flutter_test.dart';
import 'package:teenti_app/core/format.dart';
import 'package:teenti_app/core/receipt_content.dart';
import 'package:teenti_app/core/receipt_printer.dart';
import 'package:teenti_app/models/models.dart';
import 'package:teenti_app/widgets/day_chart.dart';

void main() {
  test('guessNetwork knows every Tanzanian mobile prefix', () {
    const prefixes = {
      'mpesa': ['72', '74', '75', '76', '79'],
      'mixx': ['65', '67', '70', '71', '77'],
      'airtel': ['60', '66', '68', '69', '78'],
      'halopesa': ['61', '62', '63'],
      null: ['73', '64', '22'],
    };
    prefixes.forEach((network, list) {
      for (final p in list) {
        expect(guessNetwork('0${p}2 345 678'), network, reason: p);
      }
    });
  });

  test('guessNetwork takes any way of writing the number', () {
    for (final n in ['0712 345 678', '+255 712-345-678', '712345678', '071']) {
      expect(guessNetwork(n), 'mixx', reason: n);
    }
    expect(guessNetwork(''), isNull);
    expect(guessNetwork('07'), isNull);
  });

  test('titleCase puts a capital on every word of a shop name', () {
    expect(titleCase('main shop'), 'Main Shop');
    expect(titleCase('KARIAKOO BRANCH'), 'Kariakoo Branch');
    expect(titleCase(' ABC  duka 2 '), 'ABC Duka 2');
    expect(titleCase(''), '');
  });

  test('receipt: the same words and order as on teenti.com', () {
    final r = ReceiptContent(
      Sale.fromJson({
        'receipt_no': 'R-1',
        'created_at': '2026-12-30T14:28:00Z',
        'seller': 'Neema',
        'business': {'name': 'Duka la Neema'},
        'shop': {'id': 1, 'name': 'Main shop', 'location': 'Kariakoo'},
      }),
      paymentLabel: 'Cash',
    );
    expect(r.business, 'DUKA LA NEEMA');
    expect(r.shop, 'Main shop, Kariakoo');
    expect(r.tax, ['TIN: -']);
    expect(r.details, [
      ('Receipt no', 'R-1'),
      ('Date', '30 Dec 2026, 17:28'),
      ('Served by', 'Neema'),
    ]);
    expect(r.footer, 'Asante kwa kununua! · Thank you!');
    expect(r.vat, isEmpty);
    expect(r.payment.first, ('Paid by', 'Cash'));
    final withTin = Business.fromJson({'tin': '123-456-789', 'vrn': '40-1'});
    expect(taxLines(withTin), ['TIN: 123-456-789', 'VRN: 40-1']);
  });

  test('chart: empty days count as zero, long periods go by the week', () {
    final few = dayBars({'2026-12-03': 5, '2026-12-01': 2});
    expect([for (final b in few) b.amount], [2, 0, 5]);
    final many = dayBars({'2026-01-01': 1, '2026-01-08': 2, '2026-02-10': 4});
    expect([for (final b in many) b.amount], [1, 2, 0, 0, 0, 4]);
    expect(dayBars({}), isEmpty);
  });

  test('receipt: VAT is a breakdown of the total, and it prints', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final r = ReceiptContent(
      Sale.fromJson({
        'receipt_no': 'R-2',
        'status': 'voided',
        'voided_reason': 'Wrong item',
        'note': 'Kesho',
        'business': {
          'name': 'Duka',
          'vat_registered': true,
          'receipt_footer': 'Asante',
        },
        'vat_rate': 18,
        'subtotal': 10000,
        'vat_total': 1800,
        'total': 11800,
        'items': [
          {
            'name': 'Unga',
            'qty': 2,
            'unit': 'kg',
            'unit_price': 5900,
            'line_total': 11800,
            'vat_exempt': true,
          }
        ],
      }),
      paymentLabel: 'Cash',
    );
    expect(r.total, '11,800.00');
    expect(r.vat, [
      ('VAT included (18%)', '1,800.00'),
      ('Amount without VAT', '10,000.00'),
    ]);
    expect(r.items.single.name, 'Unga *');
    expect(r.items.single.details, '2 kg × 5,900.00');
    final pdf = await ReceiptPrinter.pdf(r);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });
}
