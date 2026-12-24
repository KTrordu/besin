import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';

/// Asks before [food] takes the place of a saved food with the same name but
/// other values. Returns whether it may be saved.
Future<bool> confirmReplaceFood(BuildContext context, SavedFood food) async {
  final existing = context.read<FoodLibraryProvider>().foodReplacedBy(food);
  if (existing == null) return true;
  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.replaceFoodTitle),
      content: Text(l10n.replaceFoodBody(existing.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.replace),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
