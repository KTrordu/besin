import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../utils/days.dart';

/// The calendar for choosing a day. It goes from 2020 to a year from now, or
/// further when [initialDate] is outside that: the arrows have no limit.
Future<DateTime?> pickDay(
  BuildContext context, {
  required DateTime initialDate,
  String? helpText,
}) {
  final first = DateTime(2020);
  final last = addDays(DateTime.now(), 365);
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: initialDate.isBefore(first) ? initialDate : first,
    lastDate: initialDate.isAfter(last) ? initialDate : last,
    helpText: helpText,
  );
}

// Shared previous/next day selector card, used by the dashboard and the
// workout screen.
class DateSelector extends StatelessWidget {
  const DateSelector({super.key, required this.date, required this.onChanged});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isToday = _isToday(date);
    final locale = Localizations.localeOf(context).languageCode;
    final formatter = DateFormat('d MMMM yyyy, EEEE', locale);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onChanged(addDays(date, -1)),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final picked = await pickDay(context, initialDate: date);
                  if (picked != null) onChanged(picked);
                },
                child: Column(
                  children: [
                    Text(
                      formatter.format(date),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (isToday)
                      Text(
                        l10n.today,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onChanged(addDays(date, 1)),
            ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }
}
