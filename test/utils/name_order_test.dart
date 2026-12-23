import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/utils/days.dart';
import 'package:kalori_takip/utils/name_order.dart';

void main() {
  List<String> sorted(List<String> names, String language) =>
      [...names]..sort((a, b) => compareNames(a, b, language));

  test('Turkish letters follow the Turkish alphabet', () {
    const expected = [
      'ananas', 'Cips', 'Çay', 'Çorba', 'Dolma', 'Gözleme', 'Hurma', //
      'Ispanak', 'İçecek', 'incir', 'Ot', 'Öğle', 'Su', 'Şeker', 'Un',
      'Üzüm', 'Zeytin',
    ];
    expect(sorted(expected.reversed.toList(), 'tr'), expected);
  });

  test('elsewhere accented letters sort with their base letter', () {
    const expected = ['Apfel', 'Äpfel', 'Banane', 'Öl', 'Orange'];
    expect(sorted(expected.reversed.toList(), 'de'), expected);
    expect(sorted(['Zumo', 'Ñame', 'Nuez'], 'es'), ['Nuez', 'Ñame', 'Zumo']);
  });

  test('addDays moves by calendar days', () {
    expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
    expect(addDays(DateTime(2026, 12, 31, 15), 1), DateTime(2027));
    // 29 March 2026 has 23 hours in Berlin, 8 March in New York.
    expect(dateKey(addDays(DateTime(2026, 3, 30), -1)), '2026-03-29');
    expect(dateKey(addDays(DateTime(2026, 3, 9), -1)), '2026-03-08');
  });
}
