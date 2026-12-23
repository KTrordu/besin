import 'package:intl/intl.dart';

const _keptNewest = 7;
const _keptMonths = 6;

final _name = RegExp(r'^besin_auto_(\d{8})_(\d{6})\.json$');

String autoBackupName(DateTime time) =>
    'besin_auto_${DateFormat('yyyyMMdd_HHmmss').format(time)}.json';

/// Whether [name] has exactly the form given by [autoBackupName]. Files with
/// any other name are never listed or deleted.
bool isAutoBackupName(String name) {
  final match = _name.firstMatch(name);
  if (match == null) return false;
  // Parsing turns a 13th month into January, so compare. UTC, because an hour
  // can be missing in the phone's current time zone.
  final time = DateTime.parse('${match[1]}T${match[2]}Z');
  return autoBackupName(time) == name;
}

/// The names among [names] to delete once [latest] has been verified. Kept are
/// the newest 7 and the newest of each of the last 6 months with a backup.
/// [latest] always stays, even if the clock was set back since the others.
Set<String> autoBackupsToDelete(Iterable<String> names, String latest) {
  final others = {
    for (final name in names)
      if (name != latest && isAutoBackupName(name)) name,
  }.toList()..sort((a, b) => b.compareTo(a));
  final kept = {latest, ...others.take(_keptNewest - 1)};

  final newestOfMonth = <String, String>{};
  for (final name in [latest, ...others]..sort((a, b) => b.compareTo(a))) {
    final month = name.substring(0, 'besin_auto_yyyyMM'.length);
    newestOfMonth.putIfAbsent(month, () => name);
  }
  kept.addAll(newestOfMonth.values.take(_keptMonths));
  return others.toSet().difference(kept);
}
