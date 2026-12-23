/// Key of a day in the stored logs: `YYYY-MM-DD`.
String dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}'
    '-${date.day.toString().padLeft(2, '0')}';

/// Midnight [days] calendar days after [date]. Adding a [Duration] instead
/// would be an hour off, and so on the wrong day, across a clock change.
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);
