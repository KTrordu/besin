import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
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
    with SaveOnce {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final DecimalController _caloriesCtrl;
  late final DecimalController _proteinCtrl;
  late final DecimalController _carbsCtrl;
  late final DecimalController _fatCtrl;
  late String? _categoryId;
  final Map<String, DecimalController> _extraCtrl = {};
  Map<String, double> _extraNutrients = {};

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
    _categoryId = f?.categoryId ?? widget.initialCategoryId;
    _extraNutrients = Map<String, double>.from(f?.extraNutrients ?? {});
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
      id: widget.food?.id ?? 'fav_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      calories: _caloriesCtrl.number!,
      protein: _proteinCtrl.number ?? 0,
      carbs: _carbsCtrl.number ?? 0,
      fat: _fatCtrl.number ?? 0,
      barcode: widget.food?.barcode,
      extraNutrients: extras,
      categoryId: _categoryId,
      createdAt: widget.food?.createdAt ?? DateTime.now(),
    );

    final lib = context.read<FoodLibraryProvider>();
    if (_isEditing) {
      await lib.updateSavedFood(food);
    } else {
      await lib.addSavedFood(food);
    }
    if (mounted) Navigator.pop(context);
  }

  String? _validateNumber(String? v, {required bool required}) {
    final l10n = AppLocalizations.of(context)!;
    if (v == null || v.trim().isEmpty) {
      return required ? l10n.cannotBeEmpty : null;
    }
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

    return Scaffold(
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
              TextFormField(
                controller: _caloriesCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.caloriesKcal,
                  prefixIcon: const Icon(Icons.local_fire_department_outlined),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => _validateNumber(v, required: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _proteinCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.proteinG,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      validator: (v) => _validateNumber(v, required: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _carbsCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.carbsG,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      validator: (v) => _validateNumber(v, required: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _fatCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.fatG,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      validator: (v) => _validateNumber(v, required: false),
                    ),
                  ),
                ],
              ),
              for (final key in customNutrients) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _getExtraCtrl(key),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.extraNutrientG(key),
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  validator: (v) => _validateNumber(v, required: false),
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
    );
  }
}
