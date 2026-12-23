import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../widgets/decimal_field.dart';
import '../widgets/draft_form.dart';
import '../widgets/quantity_field.dart';
import '../widgets/save_once.dart';

/// Create or edit a library food ("Besinlerim" item) without logging it to
/// a day: name, nutrition per serving, optional category.
class SavedFoodEditScreen extends StatefulWidget {
  const SavedFoodEditScreen({super.key, this.food, this.initialCategoryId});

  final SavedFood? food;
  final String? initialCategoryId;

  @override
  State<SavedFoodEditScreen> createState() => _SavedFoodEditScreenState();
}

class _SavedFoodEditScreenState extends State<SavedFoodEditScreen>
    with SaveOnce, DraftForm {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final DecimalController _caloriesCtrl;
  late final DecimalController _proteinCtrl;
  late final DecimalController _carbsCtrl;
  late final DecimalController _fatCtrl;
  late final DecimalController _servingCtrl;
  late String? _categoryId;
  final Map<String, DecimalController> _extraCtrl = {};
  Map<String, double> _extraNutrients = {};

  /// Custom nutrients that have a field.
  late final List<String> _customNutrients;

  bool get _isEditing => widget.food != null;

  @override
  void initState() {
    super.initState();
    final f = widget.food;
    _nameCtrl = TextEditingController(text: f?.name ?? '');
    _caloriesCtrl = DecimalController(f?.calories);
    _proteinCtrl = DecimalController(f?.protein);
    _carbsCtrl = DecimalController(f?.carbs);
    _fatCtrl = DecimalController(f?.fat);
    _servingCtrl = DecimalController(f?.servingGrams);
    final category = f?.categoryId ?? widget.initialCategoryId;
    final categories = context.read<FoodLibraryProvider>().categories;
    _categoryId = categories.any((c) => c.id == category) ? category : null;
    _extraNutrients = Map<String, double>.from(f?.extraNutrients ?? {});
    _customNutrients = context.read<NutritionProvider>().customNutrients;
    startDraft(
      DraftKind.savedFood,
      recordId: f?.id,
      controllers: [
        _nameCtrl,
        _caloriesCtrl,
        _proteinCtrl,
        _carbsCtrl,
        _fatCtrl,
        _servingCtrl,
        for (final key in _customNutrients) _getExtraCtrl(key),
      ],
    );
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _nameCtrl.text,
    'category': _categoryId,
    'calories': _caloriesCtrl.toJson(),
    'protein': _proteinCtrl.toJson(),
    'carbs': _carbsCtrl.toJson(),
    'fat': _fatCtrl.toJson(),
    'serving': _servingCtrl.toJson(),
    'extraNutrients': Map.of(_extraNutrients),
    'extraFields': {
      for (final key in _customNutrients) key: _getExtraCtrl(key).toJson(),
    },
  };

  @override
  void applyDraft(Map<String, dynamic> state) {
    _nameCtrl.text = state['name'] as String;
    // The category may have been deleted since.
    final category = state['category'] as String?;
    final categories = context.read<FoodLibraryProvider>().categories;
    _categoryId = categories.any((c) => c.id == category) ? category : null;
    _caloriesCtrl.restore(state['calories']);
    _proteinCtrl.restore(state['protein']);
    _carbsCtrl.restore(state['carbs']);
    _fatCtrl.restore(state['fat']);
    // Missing in drafts written before this field existed.
    if (state['serving'] case final weight?) _servingCtrl.restore(weight);
    _extraNutrients = nutrientsFromJson(state['extraNutrients']);
    restoreExtraFields(state['extraFields'], _customNutrients, _getExtraCtrl);
  }

  DecimalController _getExtraCtrl(String key) {
    return _extraCtrl.putIfAbsent(key, () {
      final val = _extraNutrients[key];
      return DecimalController(val != null && val > 0 ? val : null);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _servingCtrl.dispose();
    for (final c in _extraCtrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await saveOnce(_saveFood);
  }

  Future<void> _saveFood() async {
    final nutrition = context.read<NutritionProvider>();
    // Nutrients without a field (removed from settings) keep their value.
    final extras = Map.of(_extraNutrients)
      ..removeWhere((key, _) => nutrition.customNutrients.contains(key));
    for (final key in nutrition.customNutrients) {
      final v = _getExtraCtrl(key).number;
      if (v != null && v > 0) extras[key] = v;
    }

    final food = SavedFood(
      id: widget.food?.id ?? draftNewId,
      name: _nameCtrl.text.trim(),
      calories: _caloriesCtrl.number!,
      protein: _proteinCtrl.number ?? 0,
      carbs: _carbsCtrl.number ?? 0,
      fat: _fatCtrl.number ?? 0,
      barcode: widget.food?.barcode,
      extraNutrients: extras,
      servingGrams: _servingCtrl.number,
      categoryId: _categoryId,
      createdAt: widget.food?.createdAt ?? DateTime.now(),
    );

    final lib = context.read<FoodLibraryProvider>();
    if (_isEditing) {
      await lib.updateSavedFood(food);
    } else {
      await lib.addSavedFood(food);
    }
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  String? _validateCalories(String? v) {
    final l10n = AppLocalizations.of(context)!;
    if (v == null || v.trim().isEmpty) return l10n.cannotBeEmpty;
    final n = parseDecimal(v);
    if (n == null) return l10n.invalidNumber;
    if (n < 0) return l10n.negativeNotAllowed;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final lib = context.watch<FoodLibraryProvider>();
    final customNutrients = context.watch<NutritionProvider>().customNutrients;

    return draftScope(
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditing ? l10n.editFood : l10n.addFood)),
        body: Form(
          key: _formKey,
          // Not a lazy ListView: fields scrolled out of view must stay mounted
          // so that validation covers them.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildDraftBanner(),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.mealName,
                    prefixIcon: const Icon(Icons.restaurant_menu_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? l10n.mealNameRequired
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String?>(
                  // Rebuilt for a value that did not come from the menu.
                  key: ValueKey(_categoryId),
                  initialValue: _categoryId,
                  decoration: InputDecoration(
                    labelText: l10n.category,
                    prefixIcon: const Icon(Icons.folder_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.categoryGeneral),
                    ),
                    for (final c in lib.sortedCategories(
                      (category) => category.displayName(l10n),
                      languageCode: l10n.localeName,
                    ))
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.displayName(l10n)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.nutritionValues,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: cs.primary),
                ),
                const SizedBox(height: 8),
                ServingGramsField.perServing(
                  controller: _servingCtrl,
                  values: [
                    _caloriesCtrl,
                    _proteinCtrl,
                    _carbsCtrl,
                    _fatCtrl,
                    for (final key in customNutrients) _getExtraCtrl(key),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _caloriesCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.caloriesKcal,
                    prefixIcon: const Icon(
                      Icons.local_fire_department_outlined,
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => _validateCalories(v),
                ),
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
                      child: DecimalField(
                        controller: _fatCtrl,
                        label: l10n.fatG,
                      ),
                    ),
                  ],
                ),
                for (final key in customNutrients) ...[
                  const SizedBox(height: 12),
                  DecimalField(
                    controller: _getExtraCtrl(key),
                    label: l10n.extraNutrientG(key),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _save,
                  icon: Icon(_isEditing ? Icons.save_outlined : Icons.add),
                  label: Text(_isEditing ? l10n.save : l10n.add),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
