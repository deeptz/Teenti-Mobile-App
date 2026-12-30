import 'package:flutter_test/flutter_test.dart';
import 'package:teenti_app/core/format.dart';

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
}
