import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/cooked_dish.dart';
import '../providers/draft_provider.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/dish_amount.dart';
import '../widgets/save_once.dart';
import '../widgets/save_warning.dart';
import '../widgets/weight_field.dart';
import 'cook_recipe_screen.dart';
import 'eat_dish_sheet.dart';
import 'vessels_screen.dart';

/// The dishes that were cooked: those with something left first, the finished
/// ones folded below.
class DishesTab extends StatelessWidget {
  const DishesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final library = context.watch<FoodLibraryProvider>();
    final nutrition = context.watch<NutritionProvider>();
    final open = <CookedDish>[];
    final done = <CookedDish>[];
    for (final dish in library.dishes) {
      (isDishOpen(dish, nutrition) ? open : done).add(dish);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const Icon(Icons.scale_outlined),
            title: Text(l10n.vessels),
            subtitle: Text(l10n.vesselsHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const VesselsScreen()),
            ),
          ),
        ),
        if (open.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.noDishes, textAlign: TextAlign.center),
          ),
        for (final dish in open)
          _DishCard(
            key: ValueKey(dish.id),
            dish: dish,
            left: nutrition.partLeftOf(dish.id),
          ),
        if (done.isNotEmpty)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text('${l10n.finishedDishes} (${done.length})'),
              children: [
                for (final dish in done)
                  _FinishedTile(
                    dish: dish,
                    left: nutrition.partLeftOf(dish.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _cookedOn(CookedDish dish, AppLocalizations l10n) =>
    DateFormat('d MMMM', l10n.localeName).format(dish.cookedAt);

Future<void> _delete(BuildContext context, CookedDish dish) async {
  final l10n = AppLocalizations.of(context)!;
  final confirmed = await confirmDelete(
    context,
    title: l10n.deleteDish,
    message: l10n.deleteDishConfirm,
  );
  if (!confirmed || !context.mounted) return;
  final drafts = context.read<DraftProvider>();
  final library = context.read<FoodLibraryProvider>();
  final deleted = await SaveWarning.of(
    context,
  ).run(() => library.deleteDish(dish.id));
  if (deleted) await drafts.removeDishMeals(dish.id);
}

Future<bool> _setFinished(
  BuildContext context,
  CookedDish dish,
  bool isFinished,
) {
  final library = context.read<FoodLibraryProvider>();
  return SaveWarning.of(
    context,
  ).run(() => library.updateDish(dish.id, (d) => d.withFinished(isFinished)));
}

class _DishCard extends StatelessWidget {
  const _DishCard({super.key, required this.dish, required this.left});

  final CookedDish dish;

  /// The part of the dish that is left.
  final double left;

  Future<void> _finish(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final library = context.read<FoodLibraryProvider>();
    // This card is gone by the time of the undo.
    final warning = SaveWarning.of(context);
    if (!await _setFinished(context, dish, true) || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.dishFinished(dish.name)),
          duration: const Duration(seconds: 6),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => warning.run(
              () => library.updateDish(dish.id, (d) => d.withFinished(false)),
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(
              Icons.soup_kitchen_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(dish.name),
            subtitle: Text(
              '${_cookedOn(dish, l10n)}\n'
              '${l10n.leftInPot(dishAmountLabel(l10n, dish, left))}',
            ),
            trailing: PopupMenuButton<VoidCallback>(
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => showDialog<void>(
                    context: context,
                    builder: (_) => _BowlsDialog(dish: dish),
                  ),
                  child: Text(l10n.bowlsMade),
                ),
                PopupMenuItem(
                  value: () => _delete(context, dish),
                  child: Text(l10n.delete),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () => _finish(context),
                  child: Text(l10n.finishDish),
                ),
                TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => _WeighSheet(dish: dish, left: left),
                  ),
                  child: Text(
                    dish.weight == null ? l10n.weighDish : l10n.reweighDish,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => showEatDishSheet(context, dish),
                  icon: const Icon(Icons.restaurant_outlined, size: 18),
                  label: Text(l10n.eatDish),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishedTile extends StatelessWidget {
  const _FinishedTile({required this.dish, required this.left});

  final CookedDish dish;
  final double left;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      title: Text(dish.name),
      subtitle: Text(
        '${_cookedOn(dish, l10n)}\n'
        '${left > 0 ? l10n.leftInPot(dishAmountLabel(l10n, dish, left)) : l10n.allEaten}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // A dish that was eaten up comes back when one of its meals goes.
          if (dish.isFinished && left > 0)
            IconButton(
              icon: const Icon(Icons.undo),
              tooltip: l10n.undo,
              onPressed: () => _setFinished(context, dish, false),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.delete,
            onPressed: () => _delete(context, dish),
          ),
        ],
      ),
    );
  }
}

/// Asks what the dish weighs now. The calories that are left are spread over
/// the new weight.
class _WeighSheet extends StatefulWidget {
  const _WeighSheet({required this.dish, required this.left});

  final CookedDish dish;
  final double left;

  @override
  State<_WeighSheet> createState() => _WeighSheetState();
}

class _WeighSheetState extends State<_WeighSheet> with SaveOnce {
  final _weight = WeightController();

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weight = (grams: _weight.net!, part: widget.left);
    await context.read<FoodLibraryProvider>().updateDish(
      widget.dish.id,
      (dish) => dish.withWeight(weight),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final dish = widget.dish;
    final calories = dish.totalCalories * widget.left;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          24,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${dish.name} · '
              '${dish.weight == null ? l10n.weighDish : l10n.reweighDish}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.reweighHint('${calories.toStringAsFixed(0)} kcal'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            WeightField(controller: _weight),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: _weight,
              builder: (_, _) => FilledButton(
                onPressed: _weight.net == null ? null : () => saveOnce(_save),
                child: Text(l10n.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BowlsDialog extends StatefulWidget {
  const _BowlsDialog({required this.dish});

  final CookedDish dish;

  @override
  State<_BowlsDialog> createState() => _BowlsDialogState();
}

class _BowlsDialogState extends State<_BowlsDialog> with SaveOnce {
  late final _bowls = QuantityController(quantity: widget.dish.bowls);

  @override
  void dispose() {
    _bowls.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bowls = _bowls.usable;
    await context.read<FoodLibraryProvider>().updateDish(
      widget.dish.id,
      (dish) => dish.withBowls(bowls),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: _bowls,
      builder: (context, _) {
        final isWrong = _bowls.text.trim().isNotEmpty && _bowls.usable == null;
        return AlertDialog(
          title: Text(widget.dish.name),
          scrollable: true,
          content: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: BowlsField(controller: _bowls, isWrong: isWrong),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: isWrong ? null : () => saveOnce(_save),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );
  }
}
