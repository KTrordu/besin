import 'package:flutter_test/flutter_test.dart';
import 'package:kalori_takip/utils/auto_backup_files.dart';

String _at(int year, int month, int day, [int hour = 12]) =>
    autoBackupName(DateTime(year, month, day, hour));

void main() {
  test('the name holds the date and time', () {
    expect(
      autoBackupName(DateTime(2026, 3, 4, 5, 6, 7)),
      'besin_auto_20260304_050607.json',
    );
  });

  test('only exact names count as automatic backups', () {
    expect(isAutoBackupName('besin_auto_20260304_050607.json'), isTrue);
    // Skipped by summer time in some countries, but a fine name elsewhere.
    expect(isAutoBackupName('besin_auto_20260329_023000.json'), isTrue);
    for (final name in [
      'besin_auto_20260304_050607 (1).json',
      'besin_auto_20260304_050607.json.bak',
      'besin_auto_20260304_050607.json\n',
      'x_besin_auto_20260304_050607.json',
      'Besin_auto_20260304_050607.json',
      'besin_auto_20261304_050607.json',
      'besin_auto_20260230_050607.json',
      'besin_auto_20260304_250607.json',
      'besin_auto_2026034_050607.json',
      'besin_before_restore_20260304_050607.json',
      'besin_backup_20260304_0506.json',
      'photo.jpg',
    ]) {
      expect(isAutoBackupName(name), isFalse, reason: name);
    }
  });

  test('the newest 7 and the newest of each of the last 6 months stay', () {
    final latest = _at(2026, 12, 24);
    final names = [
      for (var day = 10; day <= 24; day++) _at(2026, 12, day),
      for (var month = 1; month <= 11; month++) ...[
        _at(2026, month, 3),
        _at(2026, month, 20),
        _at(2026, month, 20, 18),
      ],
    ];
    final kept = names.toSet().difference(autoBackupsToDelete(names, latest));
    expect(kept, {
      for (var day = 18; day <= 24; day++) _at(2026, 12, day),
      for (var month = 7; month <= 11; month++) _at(2026, month, 20, 18),
    });
  });

  test('several backups on one day take the place of only one', () {
    final latest = _at(2026, 12, 24, 20);
    final names = [
      for (var day = 15; day <= 24; day++) _at(2026, 12, day, 9),
      for (var hour = 10; hour <= 19; hour++) _at(2026, 12, 24, hour),
      _at(2026, 12, 23, 18),
      latest,
    ];
    final kept = names.toSet().difference(autoBackupsToDelete(names, latest));
    expect(kept, {
      for (var day = 18; day <= 22; day++) _at(2026, 12, day, 9),
      _at(2026, 12, 23, 18),
      latest,
    });
  });

  test('the backup just made stands for its day even if another looks newer', () {
    final latest = _at(2026, 12, 24, 8);
    final names = [
      for (var day = 17; day <= 23; day++) _at(2026, 12, day),
      _at(2026, 12, 24, 23),
      latest,
    ];
    final kept = names.toSet().difference(autoBackupsToDelete(names, latest));
    expect(kept, {
      for (var day = 18; day <= 23; day++) _at(2026, 12, day),
      latest,
      _at(2026, 12, 24, 23), // the newest of the month
    });
  });

  test('up to 7 backups nothing is deleted', () {
    final names = [for (var day = 1; day <= 7; day++) _at(2026, 12, day)];
    expect(autoBackupsToDelete(names, names.last), isEmpty);
  });

  test('the backup just made stays although all others look newer', () {
    final latest = _at(2020, 1, 1);
    final names = [
      latest,
      for (var month = 1; month <= 12; month++) _at(2026, month, 1),
    ];
    final deleted = autoBackupsToDelete(names, latest);
    expect(deleted, isNot(contains(latest)));
    expect(deleted, {
      for (var month = 1; month <= 6; month++) _at(2026, month, 1),
    });
  });

  test('one backup with a clock far ahead does not cost the monthly ones', () {
    final latest = _at(2040, 1, 1);
    final names = [
      latest,
      for (var month = 1; month <= 5; month++) _at(2026, month, 1),
    ];
    expect(autoBackupsToDelete(names, latest), isEmpty);
  });

  test('foreign files are never up for deletion', () {
    final names = [for (var day = 1; day <= 20; day++) _at(2026, 12, day)];
    final deleted = autoBackupsToDelete([
      'notes.json',
      'besin_auto_20200101_000000 (1).json',
      ...names,
    ], names.last);
    expect(deleted, hasLength(13));
    expect(deleted.every(isAutoBackupName), isTrue);
  });
}
