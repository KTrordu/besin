import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n_ext.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../models/meal.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../services/ai_food_service.dart';
import '../utils/number_input.dart';
import '../widgets/ai_prompt_card.dart';
import '../widgets/draft_form.dart';
import '../widgets/food_form_sheet.dart';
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
    with SaveOnce, DraftForm, UnfinishedFoods {
  late final TextEditingController _nameCtrl;
  late MealType _selectedType;
  late TimeOfDay _mealTime;

  /// Whether the type still follows the time: nobody has chosen one yet.
  bool _typeFollowsTime = false;
  late List<MealItem> _items;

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
    'unfinished': unfinishedFoods,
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
    restoreUnfinishedFoods(state['unfinished']);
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
    final entry = await openFoodForm(
      id: itemId,
      title: AppLocalizations.of(context)!.addItem,
      item: item,
      isPicked: picked != null,
      inGrams: inGrams,
      remaining: (adding) => RemainingCard(
        day: _day,
        adding: adding,
        editedMealId: widget.meal?.id,
        otherItems: [
          for (final other in _items)
            if (other.id != itemId) other,
        ],
      ),
    );
    if (entry == null) return;
    setState(() {
      final idx = _items.indexWhere((i) => i.id == itemId);
      if (idx >= 0) {
        _items[idx] = entry.item;
      } else {
        _items.add(entry.item);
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
    if (!foodsAreFinished()) return;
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
      // The part of the dish that was taken does not depend on the foods.
      cooked: widget.meal?.cooked,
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
    final share = widget.meal?.cooked;
    final dish = share == null
        ? null
        : context.watch<FoodLibraryProvider>().dishById(share.dishId);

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
                  if (dish != null) ...[
                    ScanInfoBanner(message: l10n.linkedMealNote(dish.name)),
                    const SizedBox(height: 12),
                  ],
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
                            forgetUnfinishedFood(item.id);
                          }),
                        ),
                        onTap: () => _addOrEditItem(id: item.id),
                      ),
                    ),
                  ...buildUnfinishedFoods(
                    onTap: (id) => _addOrEditItem(id: id),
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
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 12,
                          runSpacing: 4,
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
