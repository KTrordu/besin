import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/utils/number_input.dart';

void main() {
  group('parseDecimal', () {
    test('accepts comma and dot, ignoring surrounding spaces', () {
      expect(parseDecimal('72,5'), 72.5);
      expect(parseDecimal('72.5'), 72.5);
      expect(parseDecimal(' 0,25 '), 0.25);
      expect(parseDecimal('0'), 0);
      expect(parseDecimal('-3'), -3);
    });

    test('returns null for anything that is not a finite number', () {
      for (final text in [
        null,
        '',
        '  ',
        'abc',
        '1,2,3',
        '1.234,5',
        'NaN',
        'Infinity',
        '-Infinity',
        '1e999',
      ]) {
        expect(parseDecimal(text), isNull, reason: '$text');
      }
    });
  });

  test('formatQuantity keeps up to 3 decimals without trailing zeros', () {
    expect(formatQuantity(0.25), '0.25');
    expect(formatQuantity(0.125), '0.125');
    expect(formatQuantity(1 / 3), '0.333');
    expect(formatQuantity(1.5), '1.5');
    expect(formatQuantity(2), '2');
    expect(formatQuantity(100), '100');
  });

  test('formatNutrient keeps up to 2 decimals without trailing zeros', () {
    expect(formatNutrient(72.456), '72.46');
    expect(formatNutrient(72.5), '72.5');
    expect(formatNutrient(200), '200');
    expect(formatNutrient(0), '0');
  });

  group('DecimalController', () {
    test('returns the exact value while the text is untouched', () {
      final c = DecimalController(1 / 3, formatQuantity);
      expect(c.text, '0.333');
      expect(c.number, 1 / 3);
      c.text = '0,5';
      expect(c.number, 0.5);
      c.text = '';
      expect(c.number, isNull);
    });

    test('setting number replaces both text and value', () {
      final c = DecimalController();
      expect(c.text, '');
      c.number = 12.345;
      expect(c.text, '12.35');
      expect(c.number, 12.345);
      c.number = null;
      expect(c.text, '');
      expect(c.number, isNull);
    });
  });
}
