import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/recipe.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';
import '../widgets/decimal_field.dart';
import '../widgets/draft_form.dart';
import '../widgets/quantity_field.dart';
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
    with SaveOnce, DraftForm {
  late final TextEditingController _nameCtrl;
  late List<RecipeIngredient> _ingredients;

  bool get _isEditing => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.recipe?.name ?? '');
    _ingredients = List.of(widget.recipe?.ingredients ?? const []);
    startDraft(
      DraftKind.recipe,
      recordId: widget.recipe?.id,
      controllers: [_nameCtrl],
    );
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _nameCtrl.text,
    'ingredients': [for (final ing in _ingredients) ing.toJson()],
  };

  @override
  void applyDraft(Map<String, dynamic> state) {
    _nameCtrl.text = state['name'] as String;
    _ingredients = [
      for (final ing in state['ingredients'] as List<dynamic>)
        RecipeIngredient.fromJson(ing as Map<String, dynamic>),
    ];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  double get _totalCalories =>
      _ingredients.fold(0.0, (s, i) => s + i.calories * i.quantity);

  String _amountOf(RecipeIngredient ing) {
    final amount = amountLabel(ing.quantity, ing.servingGrams);
    return amount.isEmpty ? '' : '  ($amount)';
  }

  Future<void> _pickFromLibrary() async {
    final food = await showModalBottomSheet<SavedFood>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SavedFoodPickerSheet(),
    );
    if (food == null) return;
    setState(() {
      _ingredients.add(
        RecipeIngredient(
          id: 'ing_${DateTime.now().millisecondsSinceEpoch}',
          foodId: food.id,
          name: food.name,
          calories: food.calories,
          protein: food.protein,
          carbs: food.carbs,
          fat: food.fat,
          extraNutrients: food.extraNutrients,
          servingGrams: food.servingGrams,
        ),
      );
    });
  }

  Future<void> _addOrEditManual({RecipeIngredient? ingredient}) async {
    final result = await showModalBottomSheet<RecipeIngredient>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _IngredientEditorSheet(ingredient: ingredient),
    );
    if (result == null) return;
    setState(() {
      final idx = _ingredients.indexWhere((i) => i.id == result.id);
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
    await saveOnce(() => _saveRecipe(name));
  }

  Future<void> _saveRecipe(String name) async {
    final lib = context.read<FoodLibraryProvider>();
    final recipe = Recipe(
      id: widget.recipe?.id ?? draftNewId,
      name: name,
      ingredients: _ingredients,
      createdAt: widget.recipe?.createdAt ?? DateTime.now(),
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
    final hasFoods = context.watch<FoodLibraryProvider>().savedFoods.isNotEmpty;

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
                    onPressed: () => setState(
                      () => _ingredients.removeWhere((i) => i.id == ing.id),
                    ),
                  ),
                  onTap: () => _addOrEditManual(ingredient: ing),
                ),
              ),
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
                    onPressed: () => _addOrEditManual(),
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

// ──────────────────────────────────────────────────
// Manual ingredient editor sheet
// ──────────────────────────────────────────────────

class _IngredientEditorSheet extends StatefulWidget {
  const _IngredientEditorSheet({this.ingredient});

  final RecipeIngredient? ingredient;

  @override
  State<_IngredientEditorSheet> createState() => _IngredientEditorSheetState();
}

class _IngredientEditorSheetState extends State<_IngredientEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final DecimalController _caloriesCtrl;
  late final DecimalController _proteinCtrl;
  late final DecimalController _carbsCtrl;
  late final DecimalController _fatCtrl;
  late final QuantityController _quantityCtrl;

  @override
  void initState() {
    super.initState();
    final i = widget.ingredient;
    _nameCtrl = TextEditingController(text: i?.name ?? '');
    _caloriesCtrl = DecimalController(i?.calories);
    _proteinCtrl = DecimalController(i?.protein);
    _carbsCtrl = DecimalController(i?.carbs);
    _fatCtrl = DecimalController(i?.fat);
    _quantityCtrl = QuantityController(
      quantity: i?.quantity ?? 1,
      servingGrams: i?.servingGrams,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _quantityCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      RecipeIngredient(
        id:
            widget.ingredient?.id ??
            'ing_${DateTime.now().millisecondsSinceEpoch}',
        foodId: widget.ingredient?.foodId,
        name: _nameCtrl.text.trim(),
        calories: _caloriesCtrl.number!,
        protein: _proteinCtrl.number ?? 0,
        carbs: _carbsCtrl.number ?? 0,
        fat: _fatCtrl.number ?? 0,
        quantity: _quantityCtrl.number ?? 1,
        // No field for these here; keep what the ingredient came with.
        extraNutrients: widget.ingredient?.extraNutrients ?? const {},
        servingGrams: _quantityCtrl.servingGrams,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Scrolls when the keyboard leaves too little room for the form.
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.addIngredient,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.mealName,
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? l10n.mealNameRequired : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DecimalField(
                    controller: _caloriesCtrl,
                    label: l10n.caloriesKcal,
                    emptyError: l10n.fieldRequired(l10n.caloriesKcal),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ServingGramsField(controller: _quantityCtrl.serving),
                ),
              ],
            ),
            const SizedBox(height: 12),
            QuantityField(controller: _quantityCtrl),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DecimalField(
                    controller: _proteinCtrl,
                    label: l10n.proteinG,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DecimalField(
                    controller: _carbsCtrl,
                    label: l10n.carbsG,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DecimalField(controller: _fatCtrl, label: l10n.fatG),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _submit, child: Text(l10n.save)),
          ],
        ),
      ),
    );
  }
}
