import 'package:flutter/material.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/meal.dart';

/// Chips for the type of a meal and a card for its time.
class MealTimeFields extends StatelessWidget {
  const MealTimeFields({
    super.key,
    required this.type,
    required this.time,
    required this.onType,
    required this.onTime,
  });

  final MealType type;
  final TimeOfDay time;
  final ValueChanged<MealType> onType;
  final ValueChanged<TimeOfDay> onTime;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in MealType.values)
              FilterChip(
                label: Text(value.l10nName(l10n)),
                selected: type == value,
                onSelected: (_) => onType(value),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
            leading: Icon(
              Icons.access_time_outlined,
              color: cs.onSurfaceVariant,
            ),
            title: Text(l10n.mealTime),
            trailing: Text(
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: time,
                helpText: l10n.selectTime,
              );
              if (picked != null && context.mounted) onTime(picked);
            },
          ),
        ),
      ],
    );
  }
}
