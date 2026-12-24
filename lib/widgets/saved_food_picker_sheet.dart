import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/food_category.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/food_history.dart';
import '../utils/number_input.dart';
import 'save_warning.dart';

/// Whether [showFoodPicker] has anything to offer. Call it while building.
bool canPickFood(BuildContext context) =>
    context.watch<FoodLibraryProvider>().savedFoods.isNotEmpty ||
    context
        .watch<NutritionProvider>()
        .getRecentLogs(FoodHistory.days)
        .any((log) => log.meals.any(FoodHistory.counts));

/// Lets the user choose a food they saved or ate lately. Without [lastAmounts]
/// it always comes as one serving.
Future<FoodPick?> showFoodPicker(
  BuildContext context, {
  bool lastAmounts = true,
}) => showModalBottomSheet<FoodPick>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => SavedFoodPickerSheet(lastAmounts: lastAmounts),
);

class SavedFoodPickerSheet extends StatefulWidget {
  const SavedFoodPickerSheet({super.key, this.lastAmounts = true});

  final bool lastAmounts;

  @override
  State<SavedFoodPickerSheet> createState() => _SavedFoodPickerSheetState();
}

class _SavedFoodPickerSheetState extends State<SavedFoodPickerSheet> {
  final _searchCtrl = TextEditingController();
  FoodCategory? _selectedCategory;
  var _showGeneral = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = _searchCtrl.text;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        // A fixed height, so that the search field stays where it is.
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchFoods,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.clearDraft,
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(_searchCtrl.clear),
                          ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: query.trim().isNotEmpty
                    ? _buildResults(query)
                    : _showGeneral || _selectedCategory != null
                    ? _buildCategory()
                    : _buildOverview(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  FoodHistory _history() => FoodHistory(
    context.watch<NutritionProvider>().getRecentLogs(FoodHistory.days),
    context.watch<FoodLibraryProvider>().savedFoods,
    lastAmounts: widget.lastAmounts,
  );

  Widget _buildResults(String query) {
    final l10n = AppLocalizations.of(context)!;
    final found = _history().search(query, l10n.localeName);
    if (found.isEmpty) return _Message(l10n.noFoodsFound);
    return ListView.builder(
      itemCount: found.length,
      itemBuilder: (_, index) => _FoodTile(found[index]),
    );
  }

  Future<void> _toggle(FoodList list) async {
    try {
      await context.read<FoodLibraryProvider>().toggleCollapsed(list);
    } catch (_) {
      if (!mounted) return;
      await showSaveError(
        context,
        AppLocalizations.of(context)!.changeNotSaved,
      );
    }
  }

  Widget _buildOverview() {
    final l10n = AppLocalizations.of(context)!;
    final lib = context.watch<FoodLibraryProvider>();
    final history = _history();
    final generalCount = lib.foodsInCategory(null).length;
    return ListView(
      children: [
        for (final (list, title, picks) in [
          (FoodList.recent, l10n.recentFoods, history.recent),
          (FoodList.frequent, l10n.frequentFoods, history.frequent),
        ])
          if (picks.isNotEmpty) ...[
            _Header(
              title,
              isCollapsed: lib.isCollapsed(list),
              onTap: () => _toggle(list),
            ),
            if (!lib.isCollapsed(list))
              for (final pick in picks) _FoodTile(pick),
          ],
        _Header(l10n.pickFromFoods),
        if (generalCount > 0)
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(l10n.categoryGeneral),
            trailing: Text('$generalCount'),
            onTap: () => setState(() => _showGeneral = true),
          ),
        for (final category in lib.sortedCategories(
          (category) => category.displayName(l10n),
          languageCode: l10n.localeName,
        ))
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(category.displayName(l10n)),
            trailing: Text('${lib.foodsInCategory(category.id).length}'),
            onTap: () => setState(() => _selectedCategory = category),
          ),
      ],
    );
  }

  Widget _buildCategory() {
    final l10n = AppLocalizations.of(context)!;
    final List<SavedFood> foods = context
        .watch<FoodLibraryProvider>()
        .foodsInCategory(_selectedCategory?.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() {
                  _selectedCategory = null;
                  _showGeneral = false;
                }),
              ),
              Expanded(
                child: Text(
                  _selectedCategory?.displayName(l10n) ?? l10n.categoryGeneral,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: foods.isEmpty
              ? _Message(l10n.noFoodsInCategory)
              : ListView.builder(
                  itemCount: foods.length,
                  itemBuilder: (_, index) => _FoodTile(FoodPick(foods[index])),
                ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, {this.isCollapsed = false, this.onTap});

  final String text;
  final bool isCollapsed;

  /// Folds the list below. Without it the list is always open.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final title = Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color),
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: title,
      );
    }
    return Semantics(
      button: true,
      expanded: !isCollapsed,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: title),
                Icon(
                  isCollapsed ? Icons.expand_more : Icons.expand_less,
                  color: color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

/// Shows the amount the food would be added with, and the calories of that.
class _FoodTile extends StatelessWidget {
  const _FoodTile(this.pick);

  final FoodPick pick;

  @override
  Widget build(BuildContext context) {
    final food = pick.food;
    final amount = amountLabel(pick.quantity, food.servingGrams);
    final calories = (food.calories * pick.quantity).toStringAsFixed(0);
    return ListTile(
      leading: pick.isSaved
          ? const Icon(Icons.star_rounded, color: Colors.amber, size: 20)
          : const Icon(Icons.history, size: 20),
      title: Text(food.name),
      subtitle: Text(
        amount.isEmpty ? '$calories kcal' : '$amount · $calories kcal',
      ),
      onTap: () => Navigator.pop(context, pick),
    );
  }
}
