import 'package:intl/intl.dart';

const _keptDays = 7;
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
/// the newest backup of each of the last 7 days with one, and the newest of
/// each of the last 6 months with one. [latest] always stays and stands for its
/// day, even if the clock was set back since the others.
Set<String> autoBackupsToDelete(Iterable<String> names, String latest) {
  final others = {
    for (final name in names)
      if (name != latest && isAutoBackupName(name)) name,
  };
  final newestFirst = [latest, ...others]..sort((a, b) => b.compareTo(a));

  final newestOfDay = <String, String>{_dayOf(latest): latest};
  final newestOfMonth = <String, String>{};
  for (final name in newestFirst) {
    newestOfDay.putIfAbsent(_dayOf(name), () => name);
    newestOfMonth.putIfAbsent(_monthOf(name), () => name);
  }
  return others.difference({
    ...newestOfDay.values.take(_keptDays),
    ...newestOfMonth.values.take(_keptMonths),
  });
}

String _dayOf(String name) => name.substring(0, 'besin_auto_yyyyMMdd'.length);
String _monthOf(String name) => name.substring(0, 'besin_auto_yyyyMM'.length);
