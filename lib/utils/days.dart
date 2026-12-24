/// Key of a day in the stored logs: `YYYY-MM-DD`.
String dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}'
    '-${date.day.toString().padLeft(2, '0')}';

/// Midnight [days] calendar days after [date]. Adding a [Duration] instead
/// would be an hour off, and so on the wrong day, across a clock change.
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Calendar days from [a] to [b], unaffected by daylight saving time.
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
