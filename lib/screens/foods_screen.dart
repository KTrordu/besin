import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/food_category.dart';
import '../models/food_category_sort_preset.dart';
import '../models/form_draft.dart';
import '../models/recipe.dart';
import '../models/saved_food.dart';
import '../providers/draft_provider.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/save_warning.dart';
import 'cook_recipe_screen.dart';
import 'dishes_tab.dart';
import 'recipe_edit_screen.dart';
import 'saved_food_edit_screen.dart';
import 'use_recipe_sheet.dart';

/// "My Foods" tab: the food library (favorites grouped by category), the
/// recipe book and the cooked dishes, sharing one bottom-nav destination.
class FoodsScreen extends StatefulWidget {
  const FoodsScreen({super.key});

  @override
  State<FoodsScreen> createState() => _FoodsScreenState();
}

class _FoodsScreenState extends State<FoodsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) setState(() {});
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onFabPressed() {
    if (_tabController.index == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SavedFoodEditScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RecipeEditScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onRecipesTab = _tabController.index == 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navFoods),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            for (final name in [
              l10n.foodsFavoritesTab,
              l10n.foodsRecipesTab,
              l10n.dishes,
            ])
              // With a large font a name would not fit its tab.
              Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text(name))),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_FavoritesTab(), _RecipesTab(), DishesTab()],
      ),
      // Dishes are added from a recipe.
      floatingActionButton: _tabController.index == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: _onFabPressed,
              icon: const Icon(Icons.add),
              // With a large font the text would run off a narrow screen.
              label: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width - 100,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(onRecipesTab ? l10n.addRecipe : l10n.addFood),
                ),
              ),
            ),
    );
  }
}

// ──────────────────────────────────────────────────
// Favorites tab: foods grouped by category
// ──────────────────────────────────────────────────

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  Future<void> _addCategory(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptCategoryName(context, title: l10n.addCategory);
    if (name == null || !context.mounted) return;
    final lib = context.read<FoodLibraryProvider>();
    await SaveWarning.of(context).run(() => lib.addCategory(name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lib = context.watch<FoodLibraryProvider>();
    final categories = lib.sortedCategories(
      (category) => category.displayName(l10n),
      languageCode: l10n.localeName,
    );
    final generalFoods = lib.foodsInCategory(null);

    if (lib.savedFoods.isEmpty && categories.isEmpty) {
      return _EmptyState(
        icon: Icons.star_outline,
        message: l10n.noSavedFoods,
        actionLabel: l10n.addCategory,
        onAction: () => _addCategory(context),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.sort),
            title: Text(l10n.categoryOrder),
            subtitle: Text(_categorySortLabel(lib, l10n)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const _CategoryOrderSheet(),
            ),
          ),
        ),
        if (lib.savedFoods.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                l10n.noSavedFoods,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        if (generalFoods.isNotEmpty) ...[
          _CategoryHeader(
            title: l10n.categoryGeneral,
            count: generalFoods.length,
          ),
          for (final f in generalFoods) _FoodTile(food: f),
        ],
        for (final c in categories) ...[
          _CategoryHeader(
            title: c.displayName(l10n),
            count: lib.foodsInCategory(c.id).length,
            category: c,
          ),
          for (final f in lib.foodsInCategory(c.id)) _FoodTile(food: f),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _addCategory(context),
          icon: const Icon(Icons.create_new_folder_outlined),
          label: Text(l10n.addCategory),
        ),
      ],
    );
  }
}

String _categorySortLabel(FoodLibraryProvider lib, AppLocalizations l10n) {
  switch (lib.categorySortSelection.mode) {
    case FoodCategorySortMode.manual:
      return l10n.manualOrder;
    case FoodCategorySortMode.alphabetical:
      return l10n.alphabeticalOrder;
    case FoodCategorySortMode.newest:
      return l10n.newestOrder;
    case FoodCategorySortMode.oldest:
      return l10n.oldestOrder;
    case FoodCategorySortMode.preset:
      for (final preset in lib.categorySortPresets) {
        if (preset.id == lib.categorySortSelection.presetId) return preset.name;
      }
      return l10n.manualOrder;
  }
}

class _CategoryOrderSheet extends StatelessWidget {
  const _CategoryOrderSheet();

  Future<void> _change(
    BuildContext context,
    Future<void> Function() save,
  ) async {
    try {
      await save();
    } catch (_) {
      if (!context.mounted) return;
      await showSaveError(
        context,
        AppLocalizations.of(context)!.changeNotSaved,
      );
    }
  }

  Future<List<String>?> _chooseOrder(
    BuildContext context,
    List<FoodCategory> categories,
  ) async {
    var ordered = List<FoodCategory>.of(categories);
    return showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.reorderCategories),
          content: SizedBox(
            width: 420,
            height: 360,
            child: ReorderableListView.builder(
              itemCount: ordered.length,
              onReorder: (oldIndex, newIndex) {
                setDialogState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final item = ordered.removeAt(oldIndex);
                  ordered.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final category = ordered[index];
                return ListTile(
                  key: ValueKey(category.id),
                  leading: const Icon(Icons.drag_handle),
                  title: Text(
                    category.displayName(AppLocalizations.of(context)!),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                ordered.map((category) => category.id).toList(),
              ),
              child: Text(AppLocalizations.of(context)!.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(BuildContext context) async {
    final lib = context.read<FoodLibraryProvider>();
    final l10n = AppLocalizations.of(context)!;
    final ids = await _chooseOrder(
      context,
      lib.sortedCategories(
        (category) => category.displayName(l10n),
        languageCode: l10n.localeName,
      ),
    );
    if (ids != null && context.mounted) {
      await _change(context, () => lib.reorderCategories(ids));
    }
  }

  Future<void> _createPreset(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptCategoryName(
      context,
      title: l10n.createSortPreset,
      fieldLabel: l10n.sortPresetName,
    );
    if (name == null || !context.mounted) return;
    final lib = context.read<FoodLibraryProvider>();
    final ids = await _chooseOrder(
      context,
      lib.sortedCategories(
        (category) => category.displayName(l10n),
        languageCode: l10n.localeName,
      ),
    );
    if (ids != null && context.mounted) {
      await _change(context, () => lib.addCategorySortPreset(name, ids));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lib = context.watch<FoodLibraryProvider>();
    final selection = lib.categorySortSelection;

    Widget modeTile(
      FoodCategorySortMode mode,
      String label, {
      Widget? trailing,
    }) {
      final isSelected = selection.mode == mode;
      return ListTile(
        leading: Icon(
          isSelected
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
        ),
        title: Text(label),
        trailing: trailing,
        onTap: () => _change(
          context,
          () => lib.selectCategorySort(FoodCategorySortSelection(mode: mode)),
        ),
      );
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                l10n.categoryOrder,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  modeTile(
                    FoodCategorySortMode.manual,
                    l10n.manualOrder,
                    trailing: IconButton(
                      tooltip: l10n.reorderCategories,
                      icon: const Icon(Icons.drag_handle),
                      onPressed: () => _reorder(context),
                    ),
                  ),
                  modeTile(
                    FoodCategorySortMode.alphabetical,
                    l10n.alphabeticalOrder,
                  ),
                  modeTile(FoodCategorySortMode.newest, l10n.newestOrder),
                  modeTile(FoodCategorySortMode.oldest, l10n.oldestOrder),
                  if (lib.categorySortPresets.isNotEmpty) const Divider(),
                  for (final preset in lib.categorySortPresets)
                    ListTile(
                      leading: Icon(
                        selection.mode == FoodCategorySortMode.preset &&
                                selection.presetId == preset.id
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(preset.name),
                      trailing: IconButton(
                        tooltip: l10n.delete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _change(
                          context,
                          () => lib.deleteCategorySortPreset(preset.id),
                        ),
                      ),
                      onTap: () => _change(
                        context,
                        () => lib.selectCategorySort(
                          FoodCategorySortSelection(
                            mode: FoodCategorySortMode.preset,
                            presetId: preset.id,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () => _createPreset(context),
                icon: const Icon(Icons.add),
                label: Text(l10n.createSortPreset),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.title,
    required this.count,
    this.category,
  });

  final String title;
  final int count;

  /// Null for the virtual "General" bucket (cannot be renamed or deleted).
  final FoodCategory? category;

  Future<void> _rename(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptCategoryName(
      context,
      title: l10n.renameCategory,
      initial: title,
    );
    if (name == null || !context.mounted) return;
    final lib = context.read<FoodLibraryProvider>();
    await SaveWarning.of(
      context,
    ).run(() => lib.renameCategory(category!.id, name));
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirmDelete(
      context,
      title: l10n.deleteCategory,
      message: l10n.deleteCategoryConfirm,
    );
    if (!confirmed || !context.mounted) return;
    final lib = context.read<FoodLibraryProvider>();
    await SaveWarning.of(context).run(() => lib.deleteCategory(category!.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(
        children: [
          Icon(Icons.folder_outlined, size: 18, color: cs.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: cs.primary),
            ),
          ),
          Text(
            l10n.foodCount(count),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (category != null)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, size: 18, color: cs.onSurfaceVariant),
              onSelected: (v) {
                if (v == 'rename') _rename(context);
                if (v == 'delete') _delete(context);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Text(l10n.renameCategory),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(l10n.deleteCategory),
                ),
              ],
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _FoodTile extends StatelessWidget {
  const _FoodTile({required this.food});

  final SavedFood food;

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirmDelete(
      context,
      title: l10n.deleteFood,
      message: l10n.deleteFoodConfirm,
    );
    if (!confirmed || !context.mounted) return;
    final drafts = context.read<DraftProvider>();
    final lib = context.read<FoodLibraryProvider>();
    final deleted = await SaveWarning.of(
      context,
    ).run(() => lib.deleteSavedFood(food.id));
    if (!deleted) return;
    await drafts.remove(draftKey(DraftKind.savedFood, recordId: food.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
        title: Text(food.name),
        subtitle: Text(
          '${food.calories.toStringAsFixed(0)} kcal'
          ' · ${l10n.protein.substring(0, 1)} ${formatMacro(food.protein)}'
          ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(food.carbs)}'
          ' · ${l10n.fat.substring(0, 1)} ${formatMacro(food.fat)}',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          onPressed: () => _delete(context),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SavedFoodEditScreen(food: food)),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Recipes tab
// ──────────────────────────────────────────────────

class _RecipesTab extends StatelessWidget {
  const _RecipesTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final recipes = context.watch<FoodLibraryProvider>().recipes;

    if (recipes.isEmpty) {
      return _EmptyState(
        icon: Icons.menu_book_outlined,
        message: l10n.noRecipes,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: recipes.length,
      itemBuilder: (context, index) => _RecipeCard(recipe: recipes[index]),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe});

  final Recipe recipe;

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirmDelete(
      context,
      title: l10n.deleteRecipe,
      message: l10n.deleteRecipeConfirm,
    );
    if (!confirmed || !context.mounted) return;
    final drafts = context.read<DraftProvider>();
    final lib = context.read<FoodLibraryProvider>();
    final deleted = await SaveWarning.of(
      context,
    ).run(() => lib.deleteRecipe(recipe.id));
    if (!deleted) return;
    for (final kind in [DraftKind.recipe, DraftKind.cook]) {
      await drafts.remove(draftKey(kind, recordId: recipe.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(Icons.menu_book_outlined, color: cs.primary),
            title: Text(recipe.name),
            subtitle: Text(
              '${l10n.ingredientCount(recipe.ingredients.length)}'
              ' · ${recipe.totalCalories.toStringAsFixed(0)} kcal'
              ' · ${l10n.protein.substring(0, 1)} ${formatMacro(recipe.totalProtein)}'
              ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(recipe.totalCarbs)}'
              ' · ${l10n.fat.substring(0, 1)} ${formatMacro(recipe.totalFat)}',
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RecipeEditScreen(recipe: recipe),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () => _delete(context),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(l10n.delete),
                  style: TextButton.styleFrom(foregroundColor: cs.error),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => CookRecipeScreen(recipe: recipe),
                    ),
                  ),
                  icon: const Icon(Icons.soup_kitchen_outlined, size: 18),
                  label: Text(l10n.cookRecipe),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => showUseRecipeSheet(context, recipe),
                  icon: const Icon(Icons.restaurant_outlined, size: 18),
                  label: Text(l10n.useRecipe),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Shared helpers
// ──────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: cs.onSurfaceVariant.withAlpha(128)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<String?> _promptCategoryName(
  BuildContext context, {
  required String title,
  String? initial,
  String? fieldLabel,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _NameDialog(title: title, initial: initial, fieldLabel: fieldLabel),
);

/// Has a state of its own, because the text field is still there while the
/// dialog closes: the controller must not be disposed before that.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, this.initial, this.fieldLabel});

  final String title;
  final String? initial;
  final String? fieldLabel;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _ctrl.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: widget.fieldLabel ?? l10n.categoryName,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
