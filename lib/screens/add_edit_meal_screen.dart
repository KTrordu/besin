import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../services/ai_food_service.dart';
import '../services/open_food_facts_service.dart';
import '../utils/number_input.dart';
import '../utils/totals_scaler.dart';
import '../widgets/ai_prompt_card.dart';
import '../widgets/barcode_scan_page.dart';
import '../widgets/confirm_replace_food.dart';
import '../widgets/decimal_field.dart';
import '../widgets/draft_form.dart';
import '../widgets/field_row.dart';
import '../widgets/quantity_field.dart';
import '../widgets/remaining_card.dart';
import '../widgets/save_once.dart';
import '../widgets/saved_food_picker_sheet.dart';
import '../widgets/scan_info_banner.dart';

class AddEditMealScreen extends StatefulWidget {
  const AddEditMealScreen({super.key, this.meal, this.draft});

  final Meal? meal;

  /// Continues this draft on its own day instead of the selected one.
  final FormDraft? draft;

  @override
  State<AddEditMealScreen> createState() => _AddEditMealScreenState();
}

class _AddEditMealScreenState extends State<AddEditMealScreen>
    with SaveOnce, DraftForm {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final DecimalController _caloriesCtrl;
  late final DecimalController _proteinCtrl;
  late final DecimalController _carbsCtrl;
  late final DecimalController _fatCtrl;
  late MealType _selectedType;
  late bool _addToFavorites;
  late final QuantityController _quantityCtrl;
  late TimeOfDay _mealTime;

  /// Whether the type still follows the time: nobody has chosen one yet.
  bool _typeFollowsTime = false;
  String? _barcode;
  bool _isSearchingBarcode = false;
  String? _scanReferenceInfo;

  /// Changes the values along with the quantity while they are totals.
  late final TotalsScaler _scaler;

  /// Custom nutrients as filled in; those with a field are read from there.
  Map<String, double> get _extraNutrients => _scaler.hidden;
  set _extraNutrients(Map<String, double> values) => _scaler.hidden = values;
  final Map<String, DecimalController> _extraCtrl = {};

  /// The day this form was opened on; it may no longer be the selected one
  /// when the user saves after midnight.
  late final DateTime _day;

  bool get _isEditing => widget.meal != null;

  /// The fields hold the meal's totals rather than one serving. Also true for
  /// the draft of an edit whose meal is gone: it is saved as a new meal, but
  /// was typed as totals.
  bool get _showsTotals => _isEditing || widget.draft?.recordId != null;

  /// Whether the edited meal was a favorite before the edit.
  bool _wasFavorite = false;

  /// Custom nutrients that have a field.
  late final List<String> _customNutrients;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    final nutrition = context.read<NutritionProvider>();
    _day = widget.draft?.day ?? nutrition.selectedDate;
    _customNutrients = nutrition.customNutrients;
    final m = widget.meal;
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _caloriesCtrl = DecimalController(m?.calories);
    _proteinCtrl = DecimalController(m?.protein);
    _carbsCtrl = DecimalController(m?.carbs);
    _fatCtrl = DecimalController(m?.fat);
    _wasFavorite = m?.isFavorite ?? false;
    _addToFavorites = _wasFavorite;
    _barcode = m?.barcode;
    _mealTime = m?.mealTime ?? TimeOfDay.fromDateTime(nutrition.now);
    _selectedType = m?.mealType ?? mealTypeAt(_mealTime);
    _typeFollowsTime = !_isEditing;
    _quantityCtrl = QuantityController(
      quantity: m?.quantity ?? 1,
      servingGrams: m?.servingGrams,
    );
    _scaler = TotalsScaler(
      _quantityCtrl,
      enabled: _showsTotals,
      hidden: Map.of(m?.extraNutrients ?? const {}),
    );
    _scaler.addFields([
      _caloriesCtrl,
      _proteinCtrl,
      _carbsCtrl,
      _fatCtrl,
      for (final key in _customNutrients) _getExtraCtrl(key),
    ]);
    startDraft(
      DraftKind.meal,
      day: _day,
      recordId: m?.id ?? widget.draft?.recordId,
      controllers: [
        _nameCtrl,
        _caloriesCtrl,
        _proteinCtrl,
        _carbsCtrl,
        _fatCtrl,
        _quantityCtrl,
        _quantityCtrl.serving,
        for (final key in _customNutrients) _getExtraCtrl(key),
      ],
    );
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _nameCtrl.text,
    'type': _selectedType.name,
    'time': [_mealTime.hour, _mealTime.minute],
    'calories': _caloriesCtrl.toJson(),
    'protein': _proteinCtrl.toJson(),
    'carbs': _carbsCtrl.toJson(),
    'fat': _fatCtrl.toJson(),
    'quantity': _quantityCtrl.toJson(),
    if (_showsTotals) 'totalsFor': _scaler.appliedQuantity,
    'extraNutrients': Map.of(_extraNutrients),
    'extraFields': {
      for (final key in _customNutrients) key: _getExtraCtrl(key).toJson(),
    },
    'barcode': _barcode,
    'scanInfo': _scanReferenceInfo,
    'favorite': _addToFavorites,
    'wasFavorite': _wasFavorite,
  };

  @override
  void applyDraft(Map<String, dynamic> state) => _scaler.refill(
    () => _applyDraft(state),
    quantity: (state['totalsFor'] as num?)?.toDouble(),
  );

  @override
  void draftEmptied() => _typeFollowsTime = !_isEditing;

  void _applyDraft(Map<String, dynamic> state) {
    _typeFollowsTime = false;
    _nameCtrl.text = state['name'] as String;
    _selectedType = MealType.values.byName(state['type'] as String);
    _mealTime = timeFromJson(state['time']);
    _caloriesCtrl.restore(state['calories']);
    _proteinCtrl.restore(state['protein']);
    _carbsCtrl.restore(state['carbs']);
    _fatCtrl.restore(state['fat']);
    _quantityCtrl.restore(state['quantity']);
    _extraNutrients = nutrientsFromJson(state['extraNutrients']);
    restoreExtraFields(state['extraFields'], _customNutrients, _getExtraCtrl);
    _barcode = state['barcode'] as String?;
    _scanReferenceInfo = state['scanInfo'] as String?;
    _addToFavorites = state['favorite'] as bool;
    if (!_isEditing) _wasFavorite = state['wasFavorite'] as bool;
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
    _quantityCtrl.dispose();
    for (final c in _extraCtrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills in another food; its values belong to the quantity set with them.
  void _refill(VoidCallback fill) => setState(() => _scaler.refill(fill));

  /// Another food replaces the custom nutrients too, shown or not.
  void _setExtraNutrients(Map<String, double> values) {
    _extraNutrients = Map.of(values);
    for (final entry in _extraCtrl.entries) {
      final val = values[entry.key];
      entry.value.number = val != null && val > 0 ? val : null;
    }
  }

  void _fillFromFood(
    SavedFood food, {
    String? referenceInfo,
    double quantity = 1,
    bool? inGrams,
  }) {
    _refill(() {
      _nameCtrl.text = food.name;
      _caloriesCtrl.number = food.calories;
      _proteinCtrl.number = food.protein;
      _carbsCtrl.number = food.carbs;
      _fatCtrl.number = food.fat;
      _quantityCtrl.setFood(
        servingGrams: food.servingGrams,
        quantity: 1,
        grams: inGrams,
      );
      _barcode = food.barcode;
      _scanReferenceInfo = referenceInfo;
      _setExtraNutrients(food.extraNutrients);
    });
    // Only now, so that totals are scaled from one serving to this amount.
    if (quantity != 1) _quantityCtrl.number = quantity;
  }

  // Only fills the form; the user reviews the values and saves manually.
  void _fillFromAi(AiFoodEstimate estimate) {
    _refill(() {
      _nameCtrl.text = estimate.name;
      _caloriesCtrl.number = estimate.totalCalories;
      _proteinCtrl.number = estimate.totalProtein;
      _carbsCtrl.number = estimate.totalCarbs;
      _fatCtrl.number = estimate.totalFat;
      _quantityCtrl.setFood(servingGrams: null, quantity: 1);
      _setExtraNutrients(const {});
      if (estimate.mealType case final type?) {
        _selectedType = type;
        _typeFollowsTime = false;
      }
      _barcode = null;
      _scanReferenceInfo = _l10n.aiEstimateBanner;
    });
  }

  Future<void> _pickFromLibrary() async {
    final pick = await showFoodPicker(context);
    if (pick == null || !mounted) return;
    _fillFromFood(pick.food, quantity: pick.quantity, inGrams: pick.inGrams);
  }

  Map<String, double> _collectExtraNutrients(List<String> activeKeys) {
    // Nutrients without a field (removed from settings) keep their value.
    final result = Map.of(_extraNutrients)
      ..removeWhere((key, _) => activeKeys.contains(key));
    for (final key in activeKeys) {
      final v = _getExtraCtrl(key).number;
      if (v != null && v > 0) result[key] = v;
    }
    return result;
  }

  Future<void> _scanBarcode() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScanPage()),
    );
    if (code == null || !mounted) return;

    final l10n = _l10n;
    final saved = context.read<FoodLibraryProvider>().savedFoodByBarcode(code);
    if (saved != null) {
      _fillFromFood(
        saved,
        referenceInfo: l10n.scanRefFromFavorites(formatQuantity(1)),
      );
      return;
    }

    final previousBarcode = _barcode;
    setState(() {
      _barcode = code;
      _isSearchingBarcode = true;
      _scanReferenceInfo = null;
    });

    final result = await OpenFoodFactsService().lookupBarcode(code);
    if (!mounted) return;

    switch (result) {
      case BarcodeFound(:final product):
        _refill(() {
          _nameCtrl.text = product.name;
          _caloriesCtrl.number = product.calories;
          _proteinCtrl.number = product.protein;
          _carbsCtrl.number = product.carbs;
          _fatCtrl.number = product.fat;
          // The form now describes one serving of another food.
          _quantityCtrl.setFood(
            servingGrams: product.servingGrams,
            quantity: _showsTotals ? 1 : null,
          );
          _setExtraNutrients(const {});
          _isSearchingBarcode = false;
          _scanReferenceInfo = product.referenceInfo(l10n);
        });
      case BarcodeNotFound():
        setState(() {
          _isSearchingBarcode = false;
          _scanReferenceInfo = null;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.productNotFound),
              duration: const Duration(seconds: 4),
            ),
          );
        }
      case BarcodeNetworkError() || BarcodeServiceError():
        setState(() {
          _isSearchingBarcode = false;
          _scanReferenceInfo = null;
          _barcode = previousBarcode;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result is BarcodeServiceError
                    ? l10n.barcodeServiceError
                    : l10n.networkError,
              ),
              duration: const Duration(seconds: 4),
            ),
          );
        }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // Editing a meal that already was a favorite never touches the library.
    final favorite = _addToFavorites && !_wasFavorite ? _enteredFood() : null;
    await saveOnce(
      () => _saveMeal(favorite),
      // Before the meal: cancelling must not leave half of it saved.
      confirm: favorite == null
          ? null
          : () => confirmReplaceFood(context, favorite),
    );
  }

  /// One serving of what the form shows, for the library.
  SavedFood _enteredFood() {
    final qty = _quantityCtrl.number ?? 0;
    // The form shows the meal's totals while editing and one serving when
    // adding. A Meal stores totals, a SavedFood stores one serving.
    final servings = _showsTotals && qty > 0 ? qty : 1.0;
    final extraNutrients = _collectExtraNutrients(
      context.read<NutritionProvider>().customNutrients,
    );
    return SavedFood(
      id: 'fav_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      calories: _caloriesCtrl.number! / servings,
      protein: (_proteinCtrl.number ?? 0) / servings,
      carbs: (_carbsCtrl.number ?? 0) / servings,
      fat: (_fatCtrl.number ?? 0) / servings,
      barcode: _barcode,
      extraNutrients: extraNutrients.map((k, v) => MapEntry(k, v / servings)),
      servingGrams: _quantityCtrl.servingGrams,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _saveMeal(SavedFood? favorite) async {
    final provider = context.read<NutritionProvider>();

    // Macros with tracking off have no field, but their controller still holds
    // the stored value, so nothing hidden is lost here.
    final calories = _caloriesCtrl.number!;
    final protein = _proteinCtrl.number ?? 0;
    final carbs = _carbsCtrl.number ?? 0;
    final fat = _fatCtrl.number ?? 0;
    final extraNutrients = _collectExtraNutrients(provider.customNutrients);
    final qty = _quantityCtrl.number!;

    // A Meal stores totals, see [_enteredFood].
    final toTotal = _showsTotals ? 1.0 : qty;

    final meal = Meal(
      id: widget.meal?.id ?? draftNewId,
      name: _nameCtrl.text.trim(),
      calories: calories * toTotal,
      protein: protein * toTotal,
      carbs: carbs * toTotal,
      fat: fat * toTotal,
      timestamp: widget.meal?.timestamp ?? DateTime.now(),
      mealTime: _mealTime,
      mealType: _selectedType,
      isFavorite: _addToFavorites,
      quantity: qty,
      servingGrams: _quantityCtrl.servingGrams,
      barcode: _barcode,
      extraNutrients: extraNutrients.map((k, v) => MapEntry(k, v * toTotal)),
      cooked: widget.meal?.cooked,
    );

    // Replaces the edited meal, or adds it should it no longer exist.
    await provider.addMeal(meal, day: _day);

    if (favorite != null && mounted) {
      await context.read<FoodLibraryProvider>().addSavedFood(favorite);
    }

    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _saveToFavoritesOnly() async {
    if (!_formKey.currentState!.validate()) return;
    final food = _enteredFood();
    await saveOnce(
      () => _saveFavorite(food),
      confirm: () => confirmReplaceFood(context, food),
    );
  }

  Future<void> _saveFavorite(SavedFood food) async {
    final l10n = _l10n;
    await context.read<FoodLibraryProvider>().addSavedFood(food);
    await finishDraft();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.savedAsTemplate)));
      Navigator.pop(context);
    }
  }

  void _delete() {
    final l10n = _l10n;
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
            onPressed: () {
              Navigator.pop(ctx);
              saveOnce(_deleteMeal);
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

  Future<void> _deleteMeal() async {
    await context.read<NutritionProvider>().deleteMeal(
      widget.meal!.id,
      day: _day,
    );
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  /// What saving would add to the day, as far as the fields can be read.
  Nutrients get _entered {
    // The form shows totals while editing and one serving when adding.
    final servings = _showsTotals ? 1.0 : _quantityCtrl.usable ?? 0.0;
    return (
      calories: _caloriesCtrl.numberOrZero * servings,
      protein: _proteinCtrl.numberOrZero * servings,
      carbs: _carbsCtrl.numberOrZero * servings,
      fat: _fatCtrl.numberOrZero * servings,
    );
  }

  Widget _buildRemaining() => ListenableBuilder(
    listenable: Listenable.merge([
      _caloriesCtrl,
      _proteinCtrl,
      _carbsCtrl,
      _fatCtrl,
      _quantityCtrl,
    ]),
    builder: (_, _) => RemainingCard(
      day: _day,
      adding: _entered,
      editedMealId: widget.meal?.id,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    return draftScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? l10n.editMeal : l10n.addMeal),
          actions: [
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(context).colorScheme.error,
                onPressed: _delete,
              ),
          ],
        ),
        body: Column(
          children: [
            _buildRemaining(),
            Expanded(child: _buildForm()),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    final l10n = _l10n;
    final provider = context.watch<NutritionProvider>();
    final foodLib = context.watch<FoodLibraryProvider>();
    final favorites = foodLib.savedFoods;
    final tp = provider.trackProtein;
    final tc = provider.trackCarbs;
    final tf = provider.trackFat;
    final customNutrients = provider.customNutrients;
    final hasMacros = tp || tc || tf;

    return Form(
      key: _formKey,
      // Not a lazy ListView: fields scrolled out of view must stay mounted
      // so that validation covers them.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildDraftBanner(),
            if (canPickFood(context)) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(l10n.pickFromFoods),
                  subtitle: favorites.isEmpty
                      ? null
                      : Text(l10n.foodCount(favorites.length)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickFromLibrary,
                ),
              ),
              const SizedBox(height: 8),
            ],

            if (!_isEditing && AiFoodService.isConfigured) ...[
              AiPromptCard(mode: AiFoodMode.single, onResult: _fillFromAi),
              const SizedBox(height: 8),
            ],

            _buildBarcodeRow(),
            if (_scanReferenceInfo != null) ...[
              const SizedBox(height: 8),
              ScanInfoBanner(message: _scanReferenceInfo!),
            ],
            const SizedBox(height: 12),

            _buildNameField(),
            const SizedBox(height: 16),
            _buildMealTypeSelector(),
            const SizedBox(height: 16),
            _buildMealTimePicker(),
            const SizedBox(height: 16),

            _buildQuantityField(),
            const SizedBox(height: 12),
            if (_showsTotals)
              ServingGramsField(controller: _quantityCtrl.serving)
            else
              ServingGramsField.perServing(
                controller: _quantityCtrl.serving,
                values: [
                  _caloriesCtrl,
                  _proteinCtrl,
                  _carbsCtrl,
                  _fatCtrl,
                  for (final key in customNutrients) _getExtraCtrl(key),
                ],
              ),
            const SizedBox(height: 16),

            if (hasMacros || customNutrients.isNotEmpty) ...[
              Text(
                _showsTotals ? l10n.nutritionValuesTotal : l10n.nutritionValues,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
            ],

            _buildCaloriesField(),
            const SizedBox(height: 12),

            if (hasMacros) ...[
              _buildMacroRow(tp, tc, tf),
              const SizedBox(height: 12),
            ],

            for (final key in customNutrients) ...[
              DecimalField(
                controller: _getExtraCtrl(key),
                label: l10n.extraNutrientG(key),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 8),

            Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: SwitchListTile(
                value: _addToFavorites,
                onChanged: (v) => setState(() => _addToFavorites = v),
                secondary: Icon(
                  _addToFavorites ? Icons.star_rounded : Icons.star_outline,
                  color: _addToFavorites ? Colors.amber : null,
                ),
                title: Text(l10n.addToFavorites),
                subtitle: Text(l10n.addToFavoritesSub),
              ),
            ),

            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: Icon(_isEditing ? Icons.save_outlined : Icons.add),
              label: Text(_isEditing ? l10n.save : l10n.add),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),

            if (!_showsTotals) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saveToFavoritesOnly,
                icon: const Icon(Icons.star_outline),
                label: Text(l10n.saveToFavoritesOnly),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Form field builders ──────────────────────

  Widget _buildNameField() {
    final l10n = _l10n;
    return TextFormField(
      controller: _nameCtrl,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: l10n.mealName,
        prefixIcon: const Icon(Icons.restaurant_menu_outlined),
        border: const OutlineInputBorder(),
      ),
      validator: (v) =>
          v == null || v.trim().isEmpty ? l10n.mealNameRequired : null,
    );
  }

  Widget _buildMealTypeSelector() {
    final l10n = _l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.category,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: MealType.values.map((type) {
            return FilterChip(
              label: Text(type.l10nName(l10n)),
              selected: _selectedType == type,
              onSelected: (_) => setState(() {
                _selectedType = type;
                _typeFollowsTime = false;
              }),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMealTimePicker() {
    final l10n = _l10n;
    final cs = Theme.of(context).colorScheme;
    final h = _mealTime.hour.toString().padLeft(2, '0');
    final m = _mealTime.minute.toString().padLeft(2, '0');
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
        leading: Icon(Icons.access_time_outlined, color: cs.onSurfaceVariant),
        title: Text(l10n.mealTime),
        trailing: Text(
          '$h:$m',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: _mealTime,
            helpText: l10n.selectTime,
          );
          if (picked == null || !mounted) return;
          setState(() {
            _mealTime = picked;
            if (_typeFollowsTime) _selectedType = mealTypeAt(picked);
          });
        },
      ),
    );
  }

  Widget _buildQuantityField() => ListenableBuilder(
    listenable: _quantityCtrl,
    builder: (_, _) {
      final l10n = _l10n;
      final qty = _quantityCtrl.number ?? 1.0;
      return QuantityField(
        controller: _quantityCtrl,
        isRequired: true,
        // An untouched quantity never stops an old meal from being saved.
        isAccepted: _isEditing && qty == widget.meal!.quantity,
        helperText: _showsTotals
            ? l10n.valuesFollowAmount
            : qty != 1.0
            ? l10n.quantityMultiplied(formatQuantity(qty))
            : l10n.singleServing,
      );
    },
  );

  Widget _buildCaloriesField() {
    final l10n = _l10n;
    return TextFormField(
      controller: _caloriesCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: l10n.caloriesKcal,
        prefixIcon: const Icon(Icons.local_fire_department_outlined),
        border: const OutlineInputBorder(),
      ),
      validator: (v) => _validateNumber(
        v,
        emptyError: l10n.fieldRequired(l10n.calories),
        invalidError: l10n.invalidNumber,
        negativeError: l10n.negativeNotAllowed,
      ),
    );
  }

  Widget _buildMacroField(
    TextEditingController ctrl,
    String label, {
    required String fieldName,
  }) => DecimalField(
    controller: ctrl,
    label: label,
    emptyError: _l10n.fieldRequired(fieldName),
  );

  Widget _buildMacroRow(bool tp, bool tc, bool tf) {
    final l10n = _l10n;
    final fields = [
      if (tp)
        _buildMacroField(_proteinCtrl, l10n.proteinG, fieldName: l10n.protein),
      if (tc) _buildMacroField(_carbsCtrl, l10n.carbsG, fieldName: l10n.carbs),
      if (tf) _buildMacroField(_fatCtrl, l10n.fatG, fieldName: l10n.fat),
    ];
    if (fields.isEmpty) return const SizedBox.shrink();
    return FieldRow(children: fields);
  }

  String? _validateNumber(
    String? v, {
    required String emptyError,
    required String invalidError,
    required String negativeError,
  }) {
    if (v == null || v.trim().isEmpty) return emptyError;
    final n = parseDecimal(v);
    if (n == null) return invalidError;
    if (n < 0) return negativeError;
    return null;
  }

  Widget _buildBarcodeRow() {
    final l10n = _l10n;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.qr_code, size: 20, color: cs.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.barcode),
                  Text(
                    _isSearchingBarcode
                        ? l10n.barcodeSearching
                        : _barcode != null
                        ? _barcode!
                        : l10n.barcodeScanHint,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: _isSearchingBarcode
                          ? cs.primary
                          : cs.onSurfaceVariant,
                      fontFamily: (_barcode != null && !_isSearchingBarcode)
                          ? 'monospace'
                          : null,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (_isSearchingBarcode)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else ...[
              if (_barcode != null)
                IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  tooltip: l10n.barcodeClear,
                  onPressed: () => setState(() {
                    _barcode = null;
                    _scanReferenceInfo = null;
                  }),
                ),
              OutlinedButton.icon(
                onPressed: _scanBarcode,
                icon: const Icon(Icons.qr_code_scanner, size: 16),
                label: Text(
                  _barcode != null ? l10n.barcodeRescan : l10n.barcodeScan,
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
