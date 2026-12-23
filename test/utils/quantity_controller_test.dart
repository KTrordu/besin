import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/utils/number_input.dart';
import 'package:kalori_takip/utils/totals_scaler.dart';

void main() {
  group('QuantityController', () {
    test('grams are the quantity times the weight of a serving', () {
      final c = QuantityController(servingGrams: 30);
      expect(c.inGrams, true);
      expect(c.text, '30');
      c.text = '45';
      expect(c.number, 1.5);
      c.text = '100';
      expect(c.number, 100 / 30); // not rounded
    });

    test('changing the unit never changes the quantity', () {
      for (final quantity in [1 / 3, 0.123456, 1.5, 7.0]) {
        final c = QuantityController(quantity: quantity, servingGrams: 30);
        for (var i = 0; i < 5; i++) {
          c.inGrams = !c.inGrams;
          expect(c.number, quantity);
        }
      }
      final typed = QuantityController(servingGrams: 30)..text = '100';
      typed.inGrams = false;
      expect(typed.text, '3.333');
      expect(typed.number, 100 / 30);
      typed.inGrams = true;
      expect(typed.text, '100');
    });

    test('grams cannot be chosen without the weight of a serving', () {
      final c = QuantityController(quantity: 2)..inGrams = true;
      expect(c.inGrams, false);
      expect(c.text, '2');
      c.serving.text = '50';
      expect(c.text, '100');
    });

    test('retyping the weight of a serving keeps quantity and unit', () {
      final c = QuantityController(quantity: 1.5, servingGrams: 100);
      for (final text in ['10', '1', '', '0', 'x', '-5', '5', '50']) {
        c.serving.text = text;
        expect(c.number, 1.5, reason: text);
      }
      expect(c.inGrams, true);
      expect(c.text, '75');
    });

    test('empty and invalid text survive a unit change', () {
      final c = QuantityController(servingGrams: 100);
      for (final text in ['', 'abc']) {
        c.text = text;
        c.inGrams = !c.inGrams;
        expect(c.text, text);
        expect(c.number, null);
      }
    });

    test('limits', () {
      final c = QuantityController(servingGrams: 1)..text = '1500';
      expect(c.usable, 1500);
      c.text = '100000';
      expect(c.usable, null);
      c.inGrams = false;
      c.text = '1000';
      expect(c.usable, null);
      c.text = '0';
      expect(c.usable, null);
    });

    test('drafts keep text, exact number and unit', () {
      final c = QuantityController(servingGrams: 30)..text = '100';
      final copy = QuantityController()
        ..restore(jsonDecode(jsonEncode(c.toJson())));
      expect(copy.text, '100');
      expect(copy.inGrams, true);
      expect(copy.number, 100 / 30);

      // Written before grams existed.
      final old = QuantityController(servingGrams: 30)
        ..restore({'text': '0.333', 'original': 1 / 3});
      expect(old.inGrams, false);
      expect(old.number, 1 / 3);
      expect(old.servingGrams, 30);
    });
  });

  group('TotalsScaler', () {
    test('150 → 15 → 150 leads back to the exact values', () {
      final quantity = QuantityController(quantity: 1.5, servingGrams: 100);
      final calories = DecimalController(1000 / 3);
      final scaler = TotalsScaler(
        quantity,
        enabled: true,
        hidden: {'Iron': 0.1},
      )..addFields([calories]);
      for (final text in ['15', '1', '', '0', 'abc', '1', '15']) {
        quantity.text = text;
      }
      expect(calories.number, closeTo(100 / 3, 1e-9));
      expect(scaler.hidden['Iron'], closeTo(0.01, 1e-12));
      quantity.text = '150';
      expect(calories.number, 1000 / 3);
      expect(scaler.hidden, {'Iron': 0.1});
    });

    test('empty and invalid quantities change nothing', () {
      final quantity = QuantityController(quantity: 2);
      final calories = DecimalController(200);
      TotalsScaler(quantity, enabled: true).addFields([calories]);
      for (final text in ['', '0', '-1', 'abc', '5000']) {
        quantity.text = text;
        expect(calories.number, 200, reason: text);
      }
    });

    test('a corrected value is what later changes start from', () {
      final quantity = QuantityController(quantity: 1);
      final calories = DecimalController(100);
      final protein = DecimalController(10);
      final fat = DecimalController();
      TotalsScaler(quantity, enabled: true).addFields([calories, protein, fat]);
      quantity.text = '2';
      calories.text = '300';
      quantity.text = '4';
      expect(calories.number, 600);
      expect(protein.number, 40);
      expect(fat.text, isEmpty);
      quantity.text = '1';
      expect(calories.number, 150);
      expect(protein.number, 10);
    });
  });

  test('amounts in lists', () {
    expect(amountLabel(1.5, 100), '150 g');
    expect(amountLabel(1, 30), '30 g');
    expect(amountLabel(1.5, null), '×1.5');
    expect(amountLabel(1, null), '');
  });
}
