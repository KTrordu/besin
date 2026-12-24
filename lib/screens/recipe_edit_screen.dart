import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/recipe.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';
import '../widgets/draft_form.dart';
import '../widgets/food_form_sheet.dart';
import '../widgets/save_once.dart';
import '../widgets/saved_food_picker_sheet.dart';

/// Create or edit a recipe: a named list of ingredients (snapshots of saved
/// foods, or manually entered) each with a serving multiplier.
class RecipeEditScreen extends StatefulWidget {
  const RecipeEditScreen({super.key, this.recipe});

  final Recipe? recipe;

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen>
    with SaveOnce, DraftForm, UnfinishedFoods {
  late final TextEditingController _nameCtrl;
  late final QuantityController _servingsCtrl;
  late List<RecipeIngredient> _ingredients;

  bool get _isEditing => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.recipe?.name ?? '');
    _servingsCtrl = QuantityController(quantity: widget.recipe?.servings);
    _ingredients = List.of(widget.recipe?.ingredients ?? const []);
    startDraft(
      DraftKind.recipe,
      recordId: widget.recipe?.id,
      controllers: [_nameCtrl, _servingsCtrl],
    );
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _nameCtrl.text,
    'servings': _servingsCtrl.toJson(),
    'ingredients': [for (final ing in _ingredients) ing.toJson()],
    'unfinished': unfinishedFoods,
  };

  @override
  void applyDraft(Map<String, dynamic> state) {
    _nameCtrl.text = state['name'] as String;
    // Missing in drafts written before the field existed.
    if (state['servings'] case final servings?) _servingsCtrl.restore(servings);
    _ingredients = [
      for (final ing in state['ingredients'] as List<dynamic>)
        RecipeIngredient.fromJson(ing as Map<String, dynamic>),
    ];
    restoreUnfinishedFoods(state['unfinished']);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _servingsCtrl.dispose();
    super.dispose();
  }

  /// The field is optional, but what is in it has to make sense.
  bool get _servingsAreWrong =>
      _servingsCtrl.text.trim().isNotEmpty && _servingsCtrl.usable == null;

  double get _totalCalories =>
      _ingredients.fold(0.0, (s, i) => s + i.calories * i.quantity);

  String _amountOf(RecipeIngredient ing) {
    final amount = amountLabel(ing.quantity, ing.servingGrams);
    return amount.isEmpty ? '' : '  ($amount)';
  }

  Future<void> _pickFromLibrary() async {
    final pick = await showFoodPicker(context, lastAmounts: false);
    if (pick == null || !mounted) return;
    final food = pick.food;
    // Asks for the amount before the food lands in the list.
    await _addOrEdit(
      picked: RecipeIngredient(
        id: _newIngredientId(),
        foodId: pick.isSaved ? food.id : null,
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
        extraNutrients: food.extraNutrients,
        servingGrams: food.servingGrams,
      ),
    );
  }

  static String _newIngredientId() =>
      'ing_${DateTime.now().microsecondsSinceEpoch}';

  /// Opens the form of the ingredient [id], of [picked], which is not in the
  /// list yet, or of a new one.
  Future<void> _addOrEdit({String? id, RecipeIngredient? picked}) async {
    final ingredientId = id ?? picked?.id ?? _newIngredientId();
    final ingredient =
        picked ?? _ingredients.where((i) => i.id == ingredientId).firstOrNull;
    final entry = await openFoodForm(
      id: ingredientId,
      title: AppLocalizations.of(context)!.addIngredient,
      item: ingredient?.toItem(),
      foodId: ingredient?.foodId,
      isPicked: picked != null,
    );
    if (entry == null) return;
    final result = RecipeIngredient.fromItem(entry.item, foodId: entry.foodId);
    setState(() {
      final idx = _ingredients.indexWhere((i) => i.id == ingredientId);
      if (idx >= 0) {
        _ingredients[idx] = result;
      } else {
        _ingredients.add(result);
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.fieldRequired(l10n.recipeName))),
      );
      return;
    }
    if (_ingredients.isEmpty) return;
    // The field may be scrolled out of sight.
    if (_servingsAreWrong) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.recipeServings} ${l10n.invalidValue}')),
      );
      return;
    }
    if (!foodsAreFinished()) return;
    await saveOnce(() => _saveRecipe(name));
  }

  Future<void> _saveRecipe(String name) async {
    final lib = context.read<FoodLibraryProvider>();
    final recipe = Recipe(
      id: widget.recipe?.id ?? draftNewId,
      name: name,
      ingredients: _ingredients,
      createdAt: widget.recipe?.createdAt ?? DateTime.now(),
      servings: _servingsCtrl.usable,
    );
    if (_isEditing) {
      await lib.updateRecipe(recipe);
    } else {
      await lib.addRecipe(recipe);
    }
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final hasFoods = canPickFood(context);

    return draftScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? l10n.editRecipe : l10n.addRecipe),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            buildDraftBanner(),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.recipeName,
                prefixIcon: const Icon(Icons.menu_book_outlined),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: _servingsCtrl,
              builder: (_, _) => TextField(
                controller: _servingsCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.recipeServings,
                  helperText: l10n.recipeServingsHint,
                  helperMaxLines: 3,
                  errorText: _servingsAreWrong ? l10n.invalidValue : null,
                  prefixIcon: const Icon(Icons.pie_chart_outline),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.list_alt_outlined, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.ingredients,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final ing in _ingredients)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(ing.name),
                  subtitle: Text(
                    '${(ing.calories * ing.quantity).toStringAsFixed(0)} kcal'
                    '${_amountOf(ing)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() {
                      _ingredients.removeWhere((i) => i.id == ing.id);
                      forgetUnfinishedFood(ing.id);
                    }),
                  ),
                  onTap: () => _addOrEdit(id: ing.id),
                ),
              ),
            ...buildUnfinishedFoods(onTap: (id) => _addOrEdit(id: id)),
            Row(
              children: [
                if (hasFoods)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromLibrary,
                      icon: const Icon(Icons.star_outline),
                      label: Text(l10n.pickFromFoods),
                    ),
                  ),
                if (hasFoods) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addOrEdit(),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addIngredient),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_ingredients.isNotEmpty)
              Card(
                margin: EdgeInsets.zero,
                color: cs.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.recipeTotal,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        '${_totalCalories.toStringAsFixed(0)} kcal',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _ingredients.isEmpty ? null : _save,
              icon: Icon(_isEditing ? Icons.save_outlined : Icons.add),
              label: Text(_isEditing ? l10n.save : l10n.add),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
