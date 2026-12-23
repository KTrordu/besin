import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/meal.dart';
import '../models/saved_food.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../services/ai_food_service.dart';
import '../services/open_food_facts_service.dart';
import '../utils/number_input.dart';
import '../widgets/ai_prompt_card.dart';
import '../widgets/barcode_scan_page.dart';
import '../widgets/decimal_field.dart';
import '../widgets/remaining_card.dart';
import '../widgets/save_once.dart';
import '../widgets/saved_food_picker_sheet.dart';
import '../widgets/scan_info_banner.dart';

/// Editor for a named meal group ("öğün"): a meal that contains multiple
/// foods, each with its own nutrition values and serving multiplier. Totals
/// are always recomputed from the items via [Meal.fromItems].
class AddMealGroupScreen extends StatefulWidget {
  const AddMealGroupScreen({
    super.key,
    this.meal,
    this.initialItems,
    this.initialName,
  });

  /// Non-null when editing an existing group meal.
  final Meal? meal;

  /// Optional pre-filled items (e.g. from a recipe).
  final List<MealItem>? initialItems;
  final String? initialName;

  @override
  State<AddMealGroupScreen> createState() => _AddMealGroupScreenState();
}

class _AddMealGroupScreenState extends State<AddMealGroupScreen> with SaveOnce {
  late final TextEditingController _nameCtrl;
  late MealType _selectedType;
  late TimeOfDay _mealTime;
  late List<MealItem> _items;

  /// The day this form was opened on; it may no longer be the selected one
  /// when the user saves after midnight.
  late final DateTime _day;

  bool get _isEditing => widget.meal != null;

  @override
  void initState() {
    super.initState();
    _day = context.read<NutritionProvider>().selectedDate;
    final m = widget.meal;
    _nameCtrl = TextEditingController(
      text: m?.name ?? widget.initialName ?? '',
    );
    _selectedType = m?.mealType ?? MealType.breakfast;
    _mealTime = m?.mealTime ?? TimeOfDay.now();
    _items = List.of(m?.items ?? widget.initialItems ?? const []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _addOrEditItem({MealItem? item}) async {
    final result = await showModalBottomSheet<MealItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ItemEditorSheet(
        item: item,
        remaining: (adding) => RemainingCard(
          day: _day,
          adding: adding,
          editedMealId: widget.meal?.id,
          otherItems: [
            for (final other in _items)
              if (other.id != item?.id) other,
          ],
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      final idx = _items.indexWhere((i) => i.id == result.id);
      if (idx >= 0) {
        _items[idx] = result;
      } else {
        _items.add(result);
      }
    });
  }

  // Appends the recognized foods as items so the prompt can be run several
  // times; the user reviews them and saves manually.
  void _fillFromAi(AiFoodEstimate estimate) {
    final l10n = AppLocalizations.of(context)!;
    final ts = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      if (_nameCtrl.text.trim().isEmpty) _nameCtrl.text = estimate.name;
      if (estimate.mealType != null) _selectedType = estimate.mealType!;
      for (var i = 0; i < estimate.items.length; i++) {
        final it = estimate.items[i];
        _items.add(
          MealItem(
            id: 'item_${ts}_$i',
            name: it.name,
            calories: it.calories,
            protein: it.protein,
            carbs: it.carbs,
            fat: it.fat,
            quantity: it.quantity,
          ),
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.aiItemsAdded(estimate.items.length))),
    );
  }

  Future<void> _pickFromLibrary() async {
    final food = await showModalBottomSheet<SavedFood>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SavedFoodPickerSheet(),
    );
    if (food == null || !mounted) return;
    // Open the item editor prefilled with the saved food so the user can
    // choose the portion (quantity) before it lands in the list.
    await _addOrEditItem(
      item: MealItem(
        id: 'item_${DateTime.now().millisecondsSinceEpoch}',
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
        extraNutrients: food.extraNutrients,
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.mealNameRequired)));
      return;
    }
    if (_items.isEmpty) return;
    await saveOnce(() => _saveMeal(name));
  }

  Future<void> _saveMeal(String name) async {
    final provider = context.read<NutritionProvider>();
    final meal = Meal.fromItems(
      id: widget.meal?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      items: _items,
      timestamp: widget.meal?.timestamp ?? DateTime.now(),
      mealTime: _mealTime,
      mealType: _selectedType,
    );
    if (_isEditing) {
      await provider.updateMeal(meal, day: _day);
    } else {
      await provider.addMeal(meal, day: _day);
    }
    if (mounted) Navigator.pop(context);
  }

  void _delete() {
    final l10n = AppLocalizations.of(context)!;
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
              context.read<NutritionProvider>().deleteMeal(
                widget.meal!.id,
                day: _day,
              );
              Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final hasFoods = context.watch<FoodLibraryProvider>().savedFoods.isNotEmpty;
    final total = totalOf(_items);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editMealGroup : l10n.addMealGroup),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: cs.error,
              onPressed: _delete,
            ),
        ],
      ),
      body: Column(
        children: [
          RemainingCard(
            day: _day,
            adding: total,
            editedMealId: widget.meal?.id,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (AiFoodService.isConfigured) ...[
                  AiPromptCard(mode: AiFoodMode.group, onResult: _fillFromAi),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.mealGroupName,
                    prefixIcon: const Icon(Icons.restaurant_outlined),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.category,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: cs.primary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MealType.values.map((type) {
                    return FilterChip(
                      label: Text(type.l10nName(l10n)),
                      selected: _selectedType == type,
                      onSelected: (_) => setState(() => _selectedType = type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                    leading: Icon(
                      Icons.access_time_outlined,
                      color: cs.onSurfaceVariant,
                    ),
                    title: Text(l10n.mealTime),
                    trailing: Text(
                      '${_mealTime.hour.toString().padLeft(2, '0')}:${_mealTime.minute.toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _mealTime,
                        helpText: l10n.selectTime,
                      );
                      if (picked != null && mounted) {
                        setState(() => _mealTime = picked);
                      }
                    },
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
                for (final item in _items)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        '${(item.calories * item.quantity).toStringAsFixed(0)} kcal'
                        ' · ${l10n.protein.substring(0, 1)} ${formatMacro(item.protein * item.quantity)}'
                        ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(item.carbs * item.quantity)}'
                        ' · ${l10n.fat.substring(0, 1)} ${formatMacro(item.fat * item.quantity)}'
                        '${item.quantity != 1.0 ? '  (×${formatQuantity(item.quantity)})' : ''}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(
                          () => _items.removeWhere((i) => i.id == item.id),
                        ),
                      ),
                      onTap: () => _addOrEditItem(item: item),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _addOrEditItem(),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.addItem),
                      ),
                    ),
                    if (hasFoods) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickFromLibrary,
                          icon: const Icon(Icons.star_outline),
                          label: Text(l10n.pickFromFoods),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (_items.isNotEmpty)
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
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: cs.onPrimaryContainer),
                          ),
                          Text(
                            '${total.calories.toStringAsFixed(0)} kcal'
                            ' · ${l10n.protein.substring(0, 1)} ${formatMacro(total.protein)}'
                            ' · ${l10n.carbs.substring(0, 1)} ${formatMacro(total.carbs)}'
                            ' · ${l10n.fat.substring(0, 1)} ${formatMacro(total.fat)}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _items.isEmpty ? null : _save,
                  icon: Icon(_isEditing ? Icons.save_outlined : Icons.add),
                  label: Text(_isEditing ? l10n.save : l10n.add),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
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
// Item editor bottom sheet
// ──────────────────────────────────────────────────

class _ItemEditorSheet extends StatefulWidget {
  const _ItemEditorSheet({this.item, required this.remaining});

  final MealItem? item;

  /// Builds the card with what is left once this food is added.
  final Widget Function(Nutrients adding) remaining;

  @override
  State<_ItemEditorSheet> createState() => _ItemEditorSheetState();
}

class _ItemEditorSheetState extends State<_ItemEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final DecimalController _caloriesCtrl;
  late final DecimalController _proteinCtrl;
  late final DecimalController _carbsCtrl;
  late final DecimalController _fatCtrl;
  late final DecimalController _quantityCtrl;
  bool _isSearchingBarcode = false;
  String? _scanInfo;
  bool _scanFailed = false;

  /// Not editable here, only carried along with the food.
  late Map<String, double> _extraNutrients;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _nameCtrl = TextEditingController(text: i?.name ?? '');
    _caloriesCtrl = DecimalController(i?.calories);
    _proteinCtrl = DecimalController(i?.protein);
    _carbsCtrl = DecimalController(i?.carbs);
    _fatCtrl = DecimalController(i?.fat);
    _quantityCtrl = DecimalController(i?.quantity ?? 1, formatQuantity);
    _extraNutrients = i?.extraNutrients ?? const {};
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

  void _fillFields({
    required String name,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    required String info,
    Map<String, double> extraNutrients = const {},
  }) {
    setState(() {
      _nameCtrl.text = name;
      _caloriesCtrl.number = calories;
      _proteinCtrl.number = protein;
      _carbsCtrl.number = carbs;
      _fatCtrl.number = fat;
      _extraNutrients = extraNutrients;
      _scanInfo = info;
      _scanFailed = false;
    });
  }

  Future<void> _scanBarcode() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScanPage()),
    );
    if (code == null || !mounted) return;
    final l10n = AppLocalizations.of(context)!;

    final saved = context.read<FoodLibraryProvider>().savedFoodByBarcode(code);
    if (saved != null) {
      _fillFields(
        name: saved.name,
        calories: saved.calories,
        protein: saved.protein,
        carbs: saved.carbs,
        fat: saved.fat,
        extraNutrients: saved.extraNutrients,
        info: l10n.scanRefFromFavorites(formatQuantity(1)),
      );
      return;
    }

    setState(() {
      _isSearchingBarcode = true;
      _scanInfo = null;
    });
    final result = await OpenFoodFactsService().lookupBarcode(code);
    if (!mounted) return;
    setState(() => _isSearchingBarcode = false);

    switch (result) {
      case BarcodeFound(:final product):
        _fillFields(
          name: product.name,
          calories: product.calories,
          protein: product.protein,
          carbs: product.carbs,
          fat: product.fat,
          info: product.referenceInfo(l10n),
        );
      case BarcodeNotFound():
        _showScanError(l10n.productNotFound);
      case BarcodeServiceError():
        _showScanError(l10n.barcodeServiceError);
      case BarcodeNetworkError():
        _showScanError(l10n.networkError);
    }
  }

  // Shown inside the sheet: a snack bar would stay hidden behind it.
  void _showScanError(String message) => setState(() {
    _scanInfo = message;
    _scanFailed = true;
  });

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      MealItem(
        id: widget.item?.id ?? 'item_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameCtrl.text.trim(),
        calories: _caloriesCtrl.number!,
        protein: _proteinCtrl.number ?? 0,
        carbs: _carbsCtrl.number ?? 0,
        fat: _fatCtrl.number ?? 0,
        quantity: _quantityCtrl.number ?? 1,
        extraNutrients: _extraNutrients,
      ),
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
    builder: (_, _) {
      final servings = _quantityCtrl.numberOrZero;
      return widget.remaining((
        calories: _caloriesCtrl.numberOrZero * servings,
        protein: _proteinCtrl.numberOrZero * servings,
        carbs: _carbsCtrl.numberOrZero * servings,
        fat: _fatCtrl.numberOrZero * servings,
      ));
    },
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Below the rounded corners of the sheet.
          const SizedBox(height: 16),
          _buildRemaining(),
          Flexible(child: _buildForm()),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final l10n = AppLocalizations.of(context)!;
    // Scrolls when the keyboard leaves too little room for the form.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.addItem,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_isSearchingBarcode)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _scanBarcode,
                    icon: const Icon(Icons.qr_code_scanner, size: 16),
                    label: Text(l10n.barcodeScan),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
              ],
            ),
            if (_scanInfo != null) ...[
              const SizedBox(height: 12),
              ScanInfoBanner(message: _scanInfo!, isError: _scanFailed),
            ],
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
                  child: DecimalField(
                    controller: _quantityCtrl,
                    label: l10n.quantityLabel,
                    allowZero: false,
                  ),
                ),
              ],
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
