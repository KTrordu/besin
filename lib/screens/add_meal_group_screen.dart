import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../services/ai_food_service.dart';
import '../services/open_food_facts_service.dart';
import '../utils/number_input.dart';
import '../widgets/ai_prompt_card.dart';
import '../widgets/barcode_scan_page.dart';
import '../widgets/decimal_field.dart';
import '../widgets/draft_form.dart';
import '../widgets/quantity_field.dart';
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
    this.draft,
  });

  /// Non-null when editing an existing group meal.
  final Meal? meal;

  /// Optional pre-filled items (e.g. from a recipe).
  final List<MealItem>? initialItems;
  final String? initialName;

  /// Continues this draft on its own day instead of the selected one.
  final FormDraft? draft;

  @override
  State<AddMealGroupScreen> createState() => _AddMealGroupScreenState();
}

class _AddMealGroupScreenState extends State<AddMealGroupScreen>
    with SaveOnce, DraftForm {
  late final TextEditingController _nameCtrl;
  late MealType _selectedType;
  late TimeOfDay _mealTime;

  /// Whether the type still follows the time: nobody has chosen one yet.
  bool _typeFollowsTime = false;
  late List<MealItem> _items;

  /// Contents of food forms that were closed without saving, by item id.
  Map<String, Map<String, dynamic>> _unfinished = {};

  /// The day this form was opened on; it may no longer be the selected one
  /// when the user saves after midnight.
  late final DateTime _day;

  bool get _isEditing => widget.meal != null;

  @override
  void initState() {
    super.initState();
    final nutrition = context.read<NutritionProvider>();
    _day = widget.draft?.day ?? nutrition.selectedDate;
    final m = widget.meal;
    _nameCtrl = TextEditingController(
      text: m?.name ?? widget.initialName ?? '',
    );
    _mealTime = m?.mealTime ?? TimeOfDay.fromDateTime(nutrition.now);
    _selectedType = m?.mealType ?? mealTypeAt(_mealTime);
    _typeFollowsTime = !_isEditing;
    _items = List.of(m?.items ?? widget.initialItems ?? const []);
    startDraft(
      DraftKind.mealGroup,
      day: _day,
      recordId: m?.id ?? widget.draft?.recordId,
      controllers: [_nameCtrl],
    );
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': _nameCtrl.text,
    'type': _selectedType.name,
    'time': [_mealTime.hour, _mealTime.minute],
    'items': [for (final item in _items) item.toJson()],
    'unfinished': Map.of(_unfinished),
  };

  @override
  void draftEmptied() => _typeFollowsTime = !_isEditing;

  @override
  void applyDraft(Map<String, dynamic> state) {
    _typeFollowsTime = false;
    _nameCtrl.text = state['name'] as String;
    _selectedType = MealType.values.byName(state['type'] as String);
    _mealTime = timeFromJson(state['time']);
    _items = [
      for (final item in state['items'] as List<dynamic>)
        MealItem.fromJson(item as Map<String, dynamic>),
    ];
    _unfinished = {
      for (final e in (state['unfinished'] as Map<String, dynamic>).entries)
        e.key: e.value as Map<String, dynamic>,
    };
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  /// Opens the food form. With an [id] that has unfinished contents it goes on
  /// from there. [picked] is a food that is not in the list yet, shown
  /// [inGrams] if that is given.
  Future<void> _addOrEditItem({
    String? id,
    MealItem? picked,
    bool? inGrams,
  }) async {
    final itemId =
        id ?? picked?.id ?? 'item_${DateTime.now().microsecondsSinceEpoch}';
    final item =
        picked ?? _items.where((other) => other.id == itemId).firstOrNull;
    final result = await showModalBottomSheet<MealItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ItemEditorSheet(
        id: itemId,
        item: item,
        unfinished: _unfinished[itemId],
        isPicked: picked != null,
        pickedInGrams: inGrams,
        onChanged: (contents) {
          if (contents == null) {
            _unfinished.remove(itemId);
          } else {
            _unfinished[itemId] = contents;
          }
          draftChanged();
        },
        remaining: (adding) => RemainingCard(
          day: _day,
          adding: adding,
          editedMealId: widget.meal?.id,
          otherItems: [
            for (final other in _items)
              if (other.id != itemId) other,
          ],
        ),
      ),
    );
    if (!mounted) return;
    // Closed without saving: show the row of the unfinished food.
    if (result == null) return setState(() {});
    setState(() {
      _unfinished.remove(itemId);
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
      if (estimate.mealType case final type?) {
        _selectedType = type;
        _typeFollowsTime = false;
      }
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
    final pick = await showFoodPicker(context);
    if (pick == null || !mounted) return;
    final food = pick.food;
    // Open the item editor prefilled with the saved food so the user can
    // choose the portion (quantity) before it lands in the list.
    await _addOrEditItem(
      picked: MealItem(
        id: 'item_${DateTime.now().microsecondsSinceEpoch}',
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
        quantity: pick.quantity,
        extraNutrients: food.extraNutrients,
        servingGrams: food.servingGrams,
      ),
      inGrams: pick.inGrams,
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
    // Saving would drop it, and the meal would be logged without that food.
    if (_unfinished.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.finishFoodFirst)));
      return;
    }
    await saveOnce(() => _saveMeal(name));
  }

  Future<void> _saveMeal(String name) async {
    final provider = context.read<NutritionProvider>();
    final meal = Meal.fromItems(
      id: widget.meal?.id ?? draftNewId,
      name: name,
      items: _items,
      timestamp: widget.meal?.timestamp ?? DateTime.now(),
      mealTime: _mealTime,
      mealType: _selectedType,
    );
    // Replaces the edited meal, or adds it should it no longer exist.
    await provider.addMeal(meal, day: _day);
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _deleteMeal() async {
    await context.read<NutritionProvider>().deleteMeal(
      widget.meal!.id,
      day: _day,
    );
    await finishDraft();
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

  String _amountOf(MealItem item) {
    final amount = amountLabel(item.quantity, item.servingGrams);
    return amount.isEmpty ? '' : '  ($amount)';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final hasFoods = canPickFood(context);
    final total = totalOf(_items);

    return draftScope(
      child: Scaffold(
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
                  buildDraftBanner(),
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
                        onSelected: (_) => setState(() {
                          _selectedType = type;
                          _typeFollowsTime = false;
                        }),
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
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
                        if (picked == null || !mounted) return;
                        setState(() {
                          _mealTime = picked;
                          if (_typeFollowsTime) {
                            _selectedType = mealTypeAt(picked);
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.list_alt_outlined,
                        size: 18,
                        color: cs.primary,
                      ),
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
                          '${_amountOf(item)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() {
                            _items.removeWhere((i) => i.id == item.id);
                            _unfinished.remove(item.id);
                          }),
                        ),
                        onTap: () => _addOrEditItem(id: item.id),
                      ),
                    ),
                  for (final id in _unfinished.keys.toList())
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(Icons.edit_note, color: cs.primary),
                        title: Text(l10n.unfinishedFood),
                        subtitle: switch (_unfinished[id]!['name']) {
                          final String name when name.trim().isNotEmpty => Text(
                            name.trim(),
                          ),
                          _ => null,
                        },
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: l10n.delete,
                          onPressed: () =>
                              setState(() => _unfinished.remove(id)),
                        ),
                        onTap: () => _addOrEditItem(id: id),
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
      ),
    );
  }
}

// ──────────────────────────────────────────────────
// Item editor bottom sheet
// ──────────────────────────────────────────────────

class _ItemEditorSheet extends StatefulWidget {
  const _ItemEditorSheet({
    required this.id,
    this.item,
    this.unfinished,
    this.isPicked = false,
    this.pickedInGrams,
    required this.onChanged,
    required this.remaining,
  });

  final String id;
  final MealItem? item;

  /// Contents to go on from, as last passed to [onChanged].
  final Map<String, dynamic>? unfinished;

  /// [item] is not in the group yet, so closing the form would lose it even
  /// before anything is typed.
  final bool isPicked;

  /// The unit a picked food starts in; null leaves that to the food.
  final bool? pickedInGrams;

  /// Told about every change, so that nothing is lost however the form closes.
  /// Null when nothing is left to save.
  final ValueChanged<Map<String, dynamic>?> onChanged;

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
  late final QuantityController _quantityCtrl;
  bool _isSearchingBarcode = false;
  String? _scanInfo;
  bool _scanFailed = false;

  /// Not editable here, only carried along with the food.
  late Map<String, double> _extraNutrients;

  /// The encoded contents that are not worth keeping.
  String? _pristine;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _nameCtrl = TextEditingController(text: i?.name ?? '');
    _caloriesCtrl = DecimalController(i?.calories);
    _proteinCtrl = DecimalController(i?.protein);
    _carbsCtrl = DecimalController(i?.carbs);
    _fatCtrl = DecimalController(i?.fat);
    _quantityCtrl = QuantityController(
      quantity: i?.quantity ?? 1,
      servingGrams: i?.servingGrams,
      grams: widget.isPicked
          ? widget.pickedInGrams ??
                QuantityController.startsInGrams(i?.servingGrams)
          : null,
    );
    _extraNutrients = i?.extraNutrients ?? const {};

    final pristine = _capture();
    if (!widget.isPicked) _pristine = jsonEncode(pristine);
    if (widget.unfinished case final contents?) {
      try {
        _apply(contents);
      } catch (_) {
        _apply(pristine);
      }
    }
    for (final ctrl in [
      _nameCtrl,
      _caloriesCtrl,
      _proteinCtrl,
      _carbsCtrl,
      _fatCtrl,
      _quantityCtrl,
      _quantityCtrl.serving,
    ]) {
      ctrl.addListener(_report);
    }
    if (widget.isPicked) _report();
  }

  Map<String, dynamic> _capture() => {
    'name': _nameCtrl.text,
    'calories': _caloriesCtrl.toJson(),
    'protein': _proteinCtrl.toJson(),
    'carbs': _carbsCtrl.toJson(),
    'fat': _fatCtrl.toJson(),
    'quantity': _quantityCtrl.toJson(),
    'extraNutrients': _extraNutrients,
    'scanInfo': _scanInfo,
    'scanFailed': _scanFailed,
  };

  void _apply(Map<String, dynamic> contents) {
    _nameCtrl.text = contents['name'] as String;
    _caloriesCtrl.restore(contents['calories']);
    _proteinCtrl.restore(contents['protein']);
    _carbsCtrl.restore(contents['carbs']);
    _fatCtrl.restore(contents['fat']);
    _quantityCtrl.restore(contents['quantity']);
    _extraNutrients = nutrientsFromJson(contents['extraNutrients']);
    _scanInfo = contents['scanInfo'] as String?;
    _scanFailed = contents['scanFailed'] as bool;
  }

  void _report() {
    if (_submitted) return;
    final contents = _capture();
    widget.onChanged(jsonEncode(contents) == _pristine ? null : contents);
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
    required double? servingGrams,
    required String info,
    Map<String, double> extraNutrients = const {},
  }) {
    setState(() {
      _nameCtrl.text = name;
      _caloriesCtrl.number = calories;
      _proteinCtrl.number = protein;
      _carbsCtrl.number = carbs;
      _fatCtrl.number = fat;
      _quantityCtrl.setFood(servingGrams: servingGrams);
      _extraNutrients = extraNutrients;
      _scanInfo = info;
      _scanFailed = false;
    });
    _report();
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
        servingGrams: saved.servingGrams,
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
          servingGrams: product.servingGrams,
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

  /// What the food is saved with: an empty field means 1.
  double? get _quantity =>
      _quantityCtrl.text.trim().isEmpty ? 1 : _quantityCtrl.number;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _submitted = true;
    Navigator.pop(
      context,
      MealItem(
        id: widget.id,
        name: _nameCtrl.text.trim(),
        calories: _caloriesCtrl.number!,
        protein: _proteinCtrl.number ?? 0,
        carbs: _carbsCtrl.number ?? 0,
        fat: _fatCtrl.number ?? 0,
        quantity: _quantity!,
        extraNutrients: _extraNutrients,
        servingGrams: _quantityCtrl.servingGrams,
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
      final servings = max(0.0, _quantity ?? 0.0);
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
            // A row of its own: the label is too long for half the width.
            ServingGramsField.perServing(
              controller: _quantityCtrl.serving,
              values: [_caloriesCtrl, _proteinCtrl, _carbsCtrl, _fatCtrl],
            ),
            const SizedBox(height: 12),
            DecimalField(
              controller: _caloriesCtrl,
              label: l10n.caloriesKcal,
              emptyError: l10n.fieldRequired(l10n.caloriesKcal),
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
