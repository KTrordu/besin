import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../utils/days.dart';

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
                  // The arrows can go further than the calendar's usual range.
                  final first = DateTime(2020);
                  final last = addDays(DateTime.now(), 365);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: date.isBefore(first) ? date : first,
                    lastDate: date.isAfter(last) ? date : last,
                  );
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
                        style:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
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
