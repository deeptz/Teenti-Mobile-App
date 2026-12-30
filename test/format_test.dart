import 'package:flutter_test/flutter_test.dart';
import 'package:teenti_app/core/format.dart';
import 'package:teenti_app/core/receipt_text.dart';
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

  test('receipts show the business and shop names in title case', () {
    final sale = Sale.fromJson({
      'receipt_no': 'R-1',
      'business': {'name': 'DUKA LA NEEMA'},
      'shop': {'id': 1, 'name': 'main shop'},
    });
    final text = buildReceiptText(sale, paymentLabel: 'Cash');
    expect(text, contains('Duka La Neema'));
    expect(text, contains('Main Shop'));
    expect(text, isNot(contains('DUKA LA NEEMA')));

    final lines = text.split('\n');
    expect(lines.where((l) => l.startsWith('Receipt no.')).single,
        endsWith('R-1'));
    expect(lines.where((l) => l.startsWith('Date and time')), hasLength(1));
    // The TIN is right below the shop, also when there is none.
    final shop = lines.indexWhere((l) => l.contains('Main Shop'));
    expect(lines[shop + 1].trim(), 'TIN: -');
    final withTin = Business.fromJson({'tin': '123-456-789', 'vrn': '40-1'});
    expect(taxLines(withTin), ['TIN: 123-456-789', 'VRN: 40-1']);
    expect(lines.indexOf('Receipt Details') + 1,
        lines.indexWhere((l) => l.startsWith('Receipt no.')));
  });

  test('chart: empty days count as zero, long periods go by the week', () {
    final few = dayBars({'2026-12-03': 5, '2026-12-01': 2});
    expect([for (final b in few) b.amount], [2, 0, 5]);
    final many = dayBars({'2026-01-01': 1, '2026-01-08': 2, '2026-02-10': 4});
    expect([for (final b in many) b.amount], [1, 2, 0, 0, 0, 4]);
    expect(dayBars({}), isEmpty);
  });

  test('receipt: VAT is a breakdown below the total', () {
    final lines = buildReceiptText(
      Sale.fromJson({
        'receipt_no': 'R-2',
        'business': {'name': 'Duka', 'vat_registered': true},
        'vat_rate': 18,
        'subtotal': 10000,
        'vat_total': 1800,
        'total': 11800,
      }),
      paymentLabel: 'Cash',
    ).split('\n');
    final total = lines.indexWhere((l) => l.startsWith('TOTAL'));
    expect(lines[total], endsWith('TZS 11,800'));
    expect(lines[total + 1], startsWith('VAT included (18%)'));
    expect(lines[total + 1], endsWith('1,800'));
    expect(lines[total + 2], startsWith('Amount without VAT'));
  });
}
