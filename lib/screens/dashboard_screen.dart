import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/cooked_dish.dart';
import '../models/daily_log.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../models/streak.dart';
import '../providers/draft_provider.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../theme/app_colors.dart';
import '../utils/days.dart';
import '../utils/number_input.dart';
import '../widgets/auto_backup_section.dart';
import '../widgets/date_selector.dart';
import '../widgets/dish_amount.dart';
import '../widgets/save_warning.dart';
import 'add_edit_meal_screen.dart';
import 'add_meal_group_screen.dart';
import 'eat_dish_sheet.dart';
import 'use_recipe_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Consumer<NutritionProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final log = provider.currentDailyLog;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar.large(
                title: Text(l10n.dashTitle),
                centerTitle: false,
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: DateSelector(
                    date: provider.selectedDate,
                    onChanged: provider.selectDate,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: AutoBackupWarning()),
              SliverToBoxAdapter(
                child: _StreakBanner(
                  streakData: provider.streakData,
                  todayGoalsMet: provider.todayGoalsMet,
                ),
              ),
              const SliverToBoxAdapter(child: _UnfinishedMealsCard()),
              if (log.isCheatDay)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: _CheatDayBanner(),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: _CalorieSummaryCard(log: log),
                  ),
                ),
                if (provider.trackProtein ||
                    provider.trackCarbs ||
                    provider.trackFat)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: _MacroCard(log: log),
                    ),
                  ),
              ],
              if (log.totalExtraNutrients.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _ExtraNutrientsBar(
                      nutrients: log.totalExtraNutrients,
                    ),
                  ),
                ),
              if (provider.enableWorkoutTracking)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _WorkoutSelector(provider: provider),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _CheatDayToggle(provider: provider),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _WaterTrackerCard(provider: provider),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              for (final type in MealType.values)
                _MealTypeSection(log: log, type: type, provider: provider),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddSheet(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.addMeal),
          ),
        );
      },
    );
  }

  void _showAddSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final library = context.read<FoodLibraryProvider>();
    final hasRecipes = library.recipes.isNotEmpty;
    final nutrition = context.read<NutritionProvider>();
    final dishes = [
      for (final dish in library.dishes)
        if (isDishOpen(dish, nutrition)) dish,
    ];
    final day = nutrition.selectedDate;
    final previous = nutrition.dailyLogOf(addDays(day, -1));
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        // Scrolls when a large font makes the list too long.
        child: ListView(
          shrinkWrap: true,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.restaurant_menu_outlined),
              title: Text(l10n.quickAddFood),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddEditMealScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.lunch_dining_outlined),
              title: Text(l10n.addMealGroup),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddMealGroupScreen()),
                );
              },
            ),
            if (hasRecipes)
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(l10n.fromRecipe),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickRecipe(context);
                },
              ),
            if (dishes.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.soup_kitchen_outlined),
                title: Text(l10n.dishes),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDish(context, dishes);
                },
              ),
            if (previous.meals.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(l10n.fromPreviousDay),
                subtitle: Text(_dayLabel(previous.date, l10n)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPreviousMeal(context, previous, day);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Copies a meal of [previous] to [day].
  Future<void> _pickPreviousMeal(
    BuildContext context,
    DailyLog previous,
    DateTime day,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final meal = await showModalBottomSheet<Meal>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  l10n.fromPreviousDay,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _dayLabel(previous.date, l10n),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final type in MealType.values)
                      for (final meal in previous.meals)
                        if (meal.mealType == type)
                          ListTile(
                            leading: Icon(_MealTypeSection._icons[type]),
                            title: Text(meal.name),
                            subtitle: Text(
                              '${type.l10nName(l10n)}'
                              ' · ${meal.calories.toStringAsFixed(0)} kcal',
                            ),
                            onTap: () => Navigator.pop(ctx, meal),
                          ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (meal != null && context.mounted) await _copyMeal(context, meal, day);
  }

  Future<void> _pickDish(BuildContext context, List<CookedDish> dishes) async {
    final l10n = AppLocalizations.of(context)!;
    final nutrition = context.read<NutritionProvider>();
    final dish = await showModalBottomSheet<CookedDish>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.dishes,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              for (final dish in dishes)
                ListTile(
                  leading: Icon(
                    Icons.soup_kitchen_outlined,
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
                  title: Text(dish.name),
                  subtitle: Text(
                    '${_dayLabel(dish.cookedAt, l10n)}\n'
                    '${l10n.leftInPot(dishAmountLabel(l10n, dish, nutrition.partLeftOf(dish.id)))}',
                  ),
                  onTap: () => Navigator.pop(ctx, dish),
                ),
            ],
          ),
        ),
      ),
    );
    if (dish != null && context.mounted) await showEatDishSheet(context, dish);
  }

  void _pickRecipe(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final recipes = ctx.read<FoodLibraryProvider>().recipes;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.fromRecipe,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: recipes.length,
                    itemBuilder: (_, index) {
                      final r = recipes[index];
                      return ListTile(
                        leading: Icon(
                          Icons.menu_book_outlined,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                        title: Text(r.name),
                        subtitle: Text(
                          '${l10n.ingredientCount(r.ingredients.length)}'
                          ' · ${r.totalCalories.toStringAsFixed(0)} kcal',
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          showUseRecipeSheet(context, r);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _dayLabel(DateTime day, AppLocalizations l10n) =>
    DateFormat('d MMMM yyyy', l10n.localeName).format(day);

void _showMessage(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
}) {
  if (!messenger.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        duration: const Duration(seconds: 6),
        persist: false,
      ),
    );
}

/// Copies [meal] to [day] and offers to take that back. Says so when the copy
/// could not be taken from the same cooked dish.
Future<void> _copyMeal(BuildContext context, Meal meal, DateTime day) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final nutrition = context.read<NutritionProvider>();
  final drafts = context.read<DraftProvider>();

  final share = meal.cooked;
  final isFromDish =
      share != null &&
      context.read<FoodLibraryProvider>().dishById(share.dishId) != null;

  try {
    final copy = await nutrition.copyMeal(
      meal,
      day: day,
      keepsCooked: isFromDish,
    );
    final copied = l10n.mealCopied(meal.name, _dayLabel(day, l10n));
    _showMessage(
      messenger,
      isFromDish && copy.cooked == null
          ? '$copied\n${l10n.copiedWithoutDish}'
          : copied,
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () async {
          try {
            await nutrition.deleteMeal(copy.id, day: day);
            await drafts.removeMealEdits(copy.id, day: day);
          } catch (_) {
            _showMessage(messenger, l10n.changeNotSaved);
          }
        },
      ),
    );
  } catch (_) {
    _showMessage(messenger, l10n.changeNotSaved);
  }
}

/// Moves [meal] to another day and offers to take that back. An unsaved edit
/// of it goes along both ways.
Future<void> _moveMeal(
  BuildContext context,
  Meal meal, {
  required DateTime from,
  required DateTime to,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final nutrition = context.read<NutritionProvider>();
  final drafts = context.read<DraftProvider>();

  Future<MovedMeal?> move(
    String id,
    DateTime from,
    DateTime to, {
    MovedMeal? undoing,
  }) async {
    final moved = await nutrition.moveMeal(
      id,
      from: from,
      to: to,
      isIdTaken: (id) => drafts.hasMealEdit(id, day: to),
      undoing: undoing,
    );
    if (moved != null) {
      await drafts.moveMealEdits(
        id,
        from: from,
        newMealId: moved.meal.id,
        to: to,
      );
    }
    return moved;
  }

  try {
    final moved = await move(meal.id, from, to);
    if (moved == null) return;
    _showMessage(
      messenger,
      l10n.mealMoved(meal.name, _dayLabel(to, l10n)),
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () async {
          try {
            await move(moved.meal.id, to, from, undoing: moved);
          } catch (_) {
            _showMessage(messenger, l10n.changeNotSaved);
          }
        },
      ),
    );
  } catch (_) {
    _showMessage(messenger, l10n.changeNotSaved);
  }
}

// ──────────────────────────────────────────────────
// Unfinished Meals Card
// ──────────────────────────────────────────────────

/// Meals that were being added when their form was closed, whatever day they
/// are for.
class _UnfinishedMealsCard extends StatelessWidget {
  const _UnfinishedMealsCard();

  void _continue(BuildContext context, FormDraft draft) {
    if (draft.kind == DraftKind.dishMeal) {
      final dish = context.read<FoodLibraryProvider>().dishById(
        draft.recordId!,
      );
      if (dish == null) {
        context.read<DraftProvider>().remove(draft.key);
        return;
      }
      showEatDishSheet(context, dish, draft: draft);
      return;
    }
    if (draft.kind == DraftKind.recipeMeal) {
      final recipe =
          context
              .read<FoodLibraryProvider>()
              .recipes
              .where((r) => r.id == draft.recordId)
              .firstOrNull ??
          UseRecipeSheet.recipeOf(draft);
      if (recipe == null) {
        context.read<DraftProvider>().remove(draft.key);
        return;
      }
      showUseRecipeSheet(context, recipe, draft: draft);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => draft.kind == DraftKind.mealGroup
            ? AddMealGroupScreen(draft: draft)
            : AddEditMealScreen(draft: draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<NutritionProvider>();
    final drafts = context.watch<DraftProvider>().unfinishedMeals(provider);
    if (drafts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.edit_note, size: 20, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.unfinished,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              for (final draft in drafts) ...[
                const SizedBox(height: 8),
                Text(
                  draft.name ?? l10n.unnamedMeal,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (draft.day != provider.today)
                  Text(
                    DateFormat(
                      'd MMMM yyyy',
                      l10n.localeName,
                    ).format(draft.day!),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () =>
                          context.read<DraftProvider>().remove(draft.key),
                      style: TextButton.styleFrom(foregroundColor: cs.error),
                      child: Text(l10n.delete),
                    ),
                    TextButton(
                      onPressed: () => _continue(context, draft),
                      child: Text(l10n.continueDraft),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Calorie Summary Card
// ──────────────────────────────────────────────────

class _CalorieSummaryCard extends StatelessWidget {
  const _CalorieSummaryCard({required this.log});

  final DailyLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final consumed = log.totalCalories;
    final goal = log.goals.calories;
    final remaining = goal - consumed;
    final progress = goal > 0 ? (consumed / goal).clamp(0.0, 1.0) : 0.0;
    final cs = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SpreadLine(
              children: [
                Text(
                  l10n.calories,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${consumed.toStringAsFixed(0)} / ${goal.toStringAsFixed(0)} kcal',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: cs.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(
                  progress >= 1.0 ? cs.error : cs.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              remaining >= 0
                  ? l10n.caloriesRemaining(remaining.toStringAsFixed(0))
                  : l10n.caloriesOver((-remaining).toStringAsFixed(0)),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: remaining >= 0 ? cs.onSurfaceVariant : cs.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Macro Progress Card
// ──────────────────────────────────────────────────

class _MacroCard extends StatelessWidget {
  const _MacroCard({required this.log});

  final DailyLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<NutritionProvider>();
    final rows = <Widget>[];

    if (provider.trackProtein) {
      rows.add(
        _MacroRow(
          label: l10n.protein,
          consumed: log.totalProtein,
          goal: log.goals.protein,
          color: kProteinColor,
          unit: 'g',
        ),
      );
    }
    if (provider.trackCarbs) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 8));
      rows.add(
        _MacroRow(
          label: l10n.carbs,
          consumed: log.totalCarbs,
          goal: log.goals.carbs,
          color: kCarbsColor,
          unit: 'g',
        ),
      );
    }
    if (provider.trackFat) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 8));
      rows.add(
        _MacroRow(
          label: l10n.fat,
          consumed: log.totalFat,
          goal: log.goals.fat,
          color: kFatColor,
          unit: 'g',
        ),
      );
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.macros, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...rows,
          ],
        ),
      ),
    );
  }
}

/// Pushes its children apart; on a narrow screen or with a large font they go
/// below each other instead of overflowing.
class _SpreadLine extends StatelessWidget {
  const _SpreadLine({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: children,
    ),
  );
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
    required this.unit,
  });

  final String label;
  final double consumed;
  final double goal;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final progress = goal > 0 ? (consumed / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SpreadLine(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              '${consumed.toStringAsFixed(1)} / ${goal.toStringAsFixed(0)} $unit',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: progress),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, value, _) {
            return Stack(
              children: [
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: value,
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: color.withAlpha(120),
                          blurRadius: value * 18.0,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────
// Meal Type Section
// ──────────────────────────────────────────────────

class _MealTypeSection extends StatelessWidget {
  const _MealTypeSection({
    required this.log,
    required this.type,
    required this.provider,
  });

  final DailyLog log;
  final MealType type;
  final NutritionProvider provider;

  static const _icons = {
    MealType.breakfast: Icons.wb_sunny_outlined,
    MealType.lunch: Icons.wb_cloudy_outlined,
    MealType.dinner: Icons.nights_stay_outlined,
    MealType.snack: Icons.apple,
    MealType.extra: Icons.cookie_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final meals = log.meals.where((m) => m.mealType == type).toList();
    if (meals.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final sectionCalories =
        '${meals.fold(0.0, (s, m) => s + m.calories).toStringAsFixed(0)} kcal';

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _icons[type],
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  type.l10nName(l10n),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  sectionCalories,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            ...meals.map(
              (m) => _MealTile(
                meal: m,
                onEdit: () {
                  // Undoing a copy or a move now would pull the meal away
                  // from under the form.
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => m.items.isNotEmpty
                          ? AddMealGroupScreen(meal: m)
                          : AddEditMealScreen(meal: m),
                    ),
                  );
                },
                onCopy: () => _copyToChosenDay(context, m),
                onMove: () => _moveToChosenDay(context, m),
                onDelete: () => _confirmDelete(context, m.id, l10n),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _copyToChosenDay(BuildContext context, Meal meal) async {
    final today = provider.today;
    final day = await pickDay(
      context,
      initialDate: today,
      helpText: AppLocalizations.of(context)!.copyToWhichDay,
    );
    if (day != null && context.mounted) await _copyMeal(context, meal, day);
  }

  Future<void> _moveToChosenDay(BuildContext context, Meal meal) async {
    final from = provider.selectedDate;
    final to = await pickDay(
      context,
      initialDate: from,
      helpText: AppLocalizations.of(context)!.moveToWhichDay,
    );
    if (to != null && context.mounted) {
      await _moveMeal(context, meal, from: from, to: to);
    }
  }

  void _confirmDelete(
    BuildContext context,
    String mealId,
    AppLocalizations l10n,
  ) {
    final day = provider.selectedDate;
    final drafts = context.read<DraftProvider>();
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteMealTitle),
        content: Text(l10n.deleteMealConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await provider.deleteMeal(mealId, day: day);
                await drafts.removeMealEdits(mealId, day: day);
              } catch (_) {
                _showMessage(messenger, l10n.changeNotSaved);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Meal Tile
// ──────────────────────────────────────────────────

class _MealTile extends StatelessWidget {
  const _MealTile({
    required this.meal,
    required this.onEdit,
    required this.onCopy,
    required this.onMove,
    required this.onDelete,
  });

  final Meal meal;
  final VoidCallback onEdit;
  final VoidCallback onCopy;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final amount = amountLabel(meal.quantity, meal.servingGrams);
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        title: Text(meal.name, style: Theme.of(context).textTheme.bodyLarge),
        subtitle: Text(
          '${meal.items.isNotEmpty ? "${l10n.mealGroupItems(meal.items.length)}  " : ""}'
          '${amount.isEmpty ? '' : '$amount  '}'
          '${l10n.protein.substring(0, 1)}: ${meal.protein.toStringAsFixed(1)}g  '
          '${l10n.carbs.substring(0, 1)}: ${meal.carbs.toStringAsFixed(1)}g  '
          '${l10n.fat.substring(0, 1)}: ${meal.fat.toStringAsFixed(1)}g',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ListTile does not let its trailing part grow with the font.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    meal.calories.toStringAsFixed(0),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'kcal',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${meal.mealTime.hour.toString().padLeft(2, '0')}:'
                    '${meal.mealTime.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.primary.withAlpha(180),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'copy') onCopy();
                if (value == 'move') onMove();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(l10n.edit)),
                PopupMenuItem(value: 'copy', child: Text(l10n.copy)),
                PopupMenuItem(value: 'move', child: Text(l10n.move)),
                PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Streak Banner
// ──────────────────────────────────────────────────

class _StreakBanner extends StatefulWidget {
  const _StreakBanner({required this.streakData, required this.todayGoalsMet});

  final StreakData streakData;
  final bool todayGoalsMet;

  @override
  State<_StreakBanner> createState() => _StreakBannerState();
}

class _StreakBannerState extends State<_StreakBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _scaleAnim;

  double get _peakScale {
    final s = widget.streakData.currentStreak;
    if (s >= 7) return 1.14;
    if (s >= 4) return 1.10;
    return 1.06;
  }

  Duration get _period {
    final s = widget.streakData.currentStreak;
    if (s >= 7) return const Duration(milliseconds: 900);
    if (s >= 4) return const Duration(milliseconds: 1100);
    return const Duration(milliseconds: 1400);
  }

  /// Follows the current streak. Without one there is nothing to animate.
  void _setupAnimation() {
    _scaleAnim = _controller.drive(
      Tween<double>(
        begin: 1.0,
        end: _peakScale,
      ).chain(CurveTween(curve: Curves.easeInOut)),
    );
    _controller.duration = _period;
    if (widget.streakData.currentStreak > 0) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _setupAnimation();
  }

  @override
  void didUpdateWidget(_StreakBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streakData.currentStreak != widget.streakData.currentStreak) {
      _setupAnimation();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final streak = widget.streakData.currentStreak;
    if (streak == 0) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    const flameOrange = kStreakGold;
    const flameDark = Color(0xFFE65100);

    final glowBlur = streak >= 7
        ? 20.0
        : streak >= 4
        ? 14.0
        : 10.0;
    final glowAlpha = streak >= 7
        ? 110
        : streak >= 4
        ? 80
        : 55;
    final spreadRadius = streak >= 7
        ? 3.0
        : streak >= 4
        ? 2.0
        : 1.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [flameDark.withAlpha(38), flameOrange.withAlpha(18)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: flameOrange.withAlpha(100)),
          boxShadow: [
            BoxShadow(
              color: flameOrange.withAlpha(46),
              blurRadius: 18,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _scaleAnim,
              builder: (_, _) => Transform.scale(
                scale: _scaleAnim.value,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: flameOrange.withAlpha(46),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: flameOrange.withAlpha(glowAlpha),
                        blurRadius: glowBlur * _scaleAnim.value,
                        spreadRadius: spreadRadius,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.local_fire_department,
                    size: 26,
                    color: flameOrange,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(streak, l10n),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: flameOrange,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle(streak, widget.todayGoalsMet, l10n),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),

            if (widget.streakData.longestStreak > 1)
              Column(
                children: [
                  Text(
                    '${widget.streakData.longestStreak}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: flameOrange.withAlpha(180),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    l10n.streakRecord,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _title(int streak, AppLocalizations l10n) {
    if (streak >= 30) return l10n.streakDaysMonthly(streak);
    if (streak >= 7) return l10n.streakDaysWeekly(streak);
    return l10n.streakDays(streak);
  }

  String _subtitle(int streak, bool todayGoalsMet, AppLocalizations l10n) {
    if (!todayGoalsMet) return l10n.streakSubtitleGoalNotMet;
    if (streak == 1) return l10n.streakSubtitleDay1;
    if (streak < 7) return l10n.streakSubtitleToWeekly(7 - streak);
    if (streak < 30) return l10n.streakSubtitleToMonthly(30 - streak);
    return l10n.streakSubtitleLegendary;
  }
}

// ──────────────────────────────────────────────────
// Water Tracker Card
// ──────────────────────────────────────────────────

class _WaterTrackerCard extends StatelessWidget {
  const _WaterTrackerCard({required this.provider});

  final NutritionProvider provider;

  static const _waterBlue = kWaterColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final intake = provider.currentDailyLog.waterIntake;
    final goalMl = provider.waterGoalMl;
    final glassMl = provider.waterGlassMl;
    final progress = (intake / goalMl).clamp(0.0, 1.0);
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _SpreadLine(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.water_drop_outlined,
                      color: _waterBlue,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.waterTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                Text(
                  '$intake / $goalMl ml',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: cs.surfaceContainerHighest,
                valueColor: const AlwaysStoppedAnimation(_waterBlue),
              ),
            ),
            const SizedBox(height: 10),
            _SpreadLine(
              children: [
                Text(
                  progress >= 1.0
                      ? l10n.waterGoalReached
                      : l10n.waterRemaining(goalMl - intake),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (intake > 0)
                      TextButton(
                        onPressed: () => SaveWarning.of(
                          context,
                        ).run(() => provider.addWater(-glassMl)),
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        child: Text('-$glassMl ml'),
                      ),
                    const SizedBox(width: 4),
                    FilledButton.icon(
                      onPressed: () => SaveWarning.of(
                        context,
                      ).run(() => provider.addWater(glassMl)),
                      icon: const Icon(Icons.add, size: 16),
                      label: Text('+$glassMl ml'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _waterBlue,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Cheat Day Banner
// ──────────────────────────────────────────────────

class _CheatDayBanner extends StatelessWidget {
  const _CheatDayBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const goldDark = kStreakGold;
    const goldLight = Color(0xFFFFD54F);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [goldDark.withAlpha(60), goldLight.withAlpha(30)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: goldDark.withAlpha(120)),
        boxShadow: [
          BoxShadow(
            color: goldDark.withAlpha(60),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text('🍔', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 10),
          Text(
            l10n.cheatDayTitle,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: goldDark,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.cheatDayBannerBody,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Cheat Day Toggle
// ──────────────────────────────────────────────────

class _CheatDayToggle extends StatelessWidget {
  const _CheatDayToggle({required this.provider});

  final NutritionProvider provider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCheat = provider.currentDailyLog.isCheatDay;
    const goldDark = kStreakGold;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isCheat
            ? BorderSide(color: goldDark.withAlpha(150), width: 1.5)
            : BorderSide.none,
      ),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
        title: Row(
          children: [
            Flexible(
              child: Text(
                l10n.cheatDay,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isCheat ? goldDark : null,
                  fontWeight: isCheat ? FontWeight.bold : null,
                ),
              ),
            ),
            if (isCheat) ...[const SizedBox(width: 6), const Text('🍔')],
          ],
        ),
        subtitle: Text(
          isCheat ? l10n.cheatDayActiveSubtitle : l10n.cheatDayInactiveSubtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        value: isCheat,
        onChanged: (val) => SaveWarning.of(
          context,
        ).run(() => provider.updateCheatDay(val)),
        activeThumbColor: goldDark,
        activeTrackColor: goldDark.withAlpha(100),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Extra Nutrients Bar
// ──────────────────────────────────────────────────

class _ExtraNutrientsBar extends StatelessWidget {
  const _ExtraNutrientsBar({required this.nutrients});

  final Map<String, double> nutrients;

  @override
  Widget build(BuildContext context) {
    final visibleEntries = nutrients.entries.where((e) => e.value > 0).toList();
    if (visibleEntries.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: visibleEntries
          .map(
            (e) => Chip(
              avatar: const Icon(Icons.science_outlined, size: 14),
              label: Text(
                '${e.key}: ${e.value.toStringAsFixed(1)} g',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              visualDensity: VisualDensity.compact,
            ),
          )
          .toList(),
    );
  }
}

// ──────────────────────────────────────────────────
// Workout Selector
// ──────────────────────────────────────────────────

class _WorkoutSelector extends StatelessWidget {
  const _WorkoutSelector({required this.provider});

  final NutritionProvider provider;

  static const _icons = {
    WorkoutType.push: Icons.fitness_center,
    WorkoutType.pull: Icons.sports,
    WorkoutType.legs: Icons.directions_run,
    WorkoutType.rest: Icons.bedtime_outlined,
    WorkoutType.light: Icons.directions_walk,
    WorkoutType.upperBody: Icons.accessibility_new_outlined,
    WorkoutType.lowerBody: Icons.airline_seat_legroom_extra_outlined,
    WorkoutType.fullBody: Icons.sports_gymnastics,
    WorkoutType.none: Icons.radio_button_unchecked,
  };

  static const _displayOrder = [
    WorkoutType.push,
    WorkoutType.pull,
    WorkoutType.legs,
    WorkoutType.fullBody,
    WorkoutType.upperBody,
    WorkoutType.lowerBody,
    WorkoutType.rest,
    WorkoutType.light,
    WorkoutType.none,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selected = provider.currentDailyLog.workoutType;
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.fitness_center, size: 16, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.workout,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _displayOrder.map((type) {
                return ChoiceChip(
                  avatar: Icon(_icons[type], size: 14),
                  label: Text(type.l10nName(l10n)),
                  selected: selected == type,
                  onSelected: (_) => SaveWarning.of(
                    context,
                  ).run(() => provider.updateWorkoutType(type)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
