import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/meal.dart';
import '../providers/food_library_provider.dart';
import '../services/open_food_facts_service.dart';
import '../utils/number_input.dart';
import 'barcode_scan_page.dart';
import 'decimal_field.dart';
import 'draft_form.dart';
import 'field_row.dart';
import 'quantity_field.dart';
import 'remaining_card.dart';
import 'scan_info_banner.dart';

/// A food as entered in [FoodFormSheet], and the saved food it comes from.
typedef FoodEntry = ({MealItem item, String? foodId});

/// For forms with a list of foods, each edited in a [FoodFormSheet]. A food
/// form that is closed without saving stays in the draft of the whole form.
///
/// Put [unfinishedFoods] into `captureDraft`, call [restoreUnfinishedFoods] in
/// `applyDraft`, and ask [foodsAreFinished] before saving.
mixin UnfinishedFoods<T extends StatefulWidget> on DraftForm<T> {
  /// Contents of the closed food forms, by the id of the food.
  Map<String, Map<String, dynamic>> _unfinished = {};

  Map<String, dynamic> get unfinishedFoods => Map.of(_unfinished);

  /// [json] is null in drafts written before the form kept them.
  void restoreUnfinishedFoods(Object? json) => _unfinished = {
    for (final e in (json as Map<String, dynamic>? ?? const {}).entries)
      e.key: e.value as Map<String, dynamic>,
  };

  void forgetUnfinishedFood(String id) => _unfinished.remove(id);

  /// Opens the form of the food [id], which goes on from unfinished contents if
  /// there are any. [isPicked] says that [item] is not in the list yet; it is
  /// shown [inGrams] if that is given. Null when closed without saving.
  Future<FoodEntry?> openFoodForm({
    required String id,
    required String title,
    MealItem? item,
    String? foodId,
    bool isPicked = false,
    bool? inGrams,
    Widget Function(Nutrients adding)? remaining,
  }) async {
    final entry = await showModalBottomSheet<FoodEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FoodFormSheet(
        id: id,
        title: title,
        item: item,
        foodId: foodId,
        unfinished: _unfinished[id],
        isPicked: isPicked,
        pickedInGrams: inGrams,
        onChanged: (contents) {
          if (contents == null) {
            _unfinished.remove(id);
          } else {
            _unfinished[id] = contents;
          }
          draftChanged();
        },
        remaining: remaining,
      ),
    );
    if (!mounted) return null;
    // Also shows the row of a food that was left unfinished.
    setState(() {
      if (entry != null) _unfinished.remove(id);
    });
    return entry;
  }

  /// Whether nothing is unfinished; otherwise tells the user. Saving would drop
  /// it, and the record would lack that food.
  bool foodsAreFinished() {
    if (_unfinished.isEmpty) return true;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.finishFoodFirst)));
    return false;
  }

  /// One row for each unfinished food.
  List<Widget> buildUnfinishedFoods({required void Function(String id) onTap}) {
    final l10n = AppLocalizations.of(context)!;
    return [
      for (final MapEntry(key: id, value: contents) in _unfinished.entries)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Icon(
              Icons.edit_note,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(l10n.unfinishedFood),
            subtitle: switch (contents['name']) {
              final String name when name.trim().isNotEmpty => Text(
                name.trim(),
              ),
              _ => null,
            },
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18),
              tooltip: l10n.delete,
              onPressed: () => setState(() => _unfinished.remove(id)),
            ),
            onTap: () => onTap(id),
          ),
        ),
    ];
  }
}

/// The form of one food in a list, with its values per serving and its amount.
/// Closes with a [FoodEntry] when saved.
class FoodFormSheet extends StatefulWidget {
  const FoodFormSheet({
    super.key,
    required this.id,
    required this.title,
    this.item,
    this.foodId,
    this.unfinished,
    this.isPicked = false,
    this.pickedInGrams,
    required this.onChanged,
    this.remaining,
  });

  final String id;
  final String title;
  final MealItem? item;

  /// The saved food that [item] comes from.
  final String? foodId;

  /// Contents to go on from, as last passed to [onChanged].
  final Map<String, dynamic>? unfinished;

  /// [item] is not in the list yet, so closing the form would lose it even
  /// before anything is typed.
  final bool isPicked;

  /// The unit a picked food starts in; null leaves that to the food.
  final bool? pickedInGrams;

  /// Told about every change, so that nothing is lost however the form closes.
  /// Null when nothing is left to save.
  final ValueChanged<Map<String, dynamic>?> onChanged;

  /// Builds the card with what is left once this food is added. Null when the
  /// food is not for a day.
  final Widget Function(Nutrients adding)? remaining;

  @override
  State<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends State<FoodFormSheet> {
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
  String? _foodId;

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
    _foodId = widget.foodId;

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
    'foodId': ?_foodId,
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
    _foodId = contents['foodId'] as String?;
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
    String? foodId,
  }) {
    setState(() {
      _nameCtrl.text = name;
      _caloriesCtrl.number = calories;
      _proteinCtrl.number = protein;
      _carbsCtrl.number = carbs;
      _fatCtrl.number = fat;
      _quantityCtrl.setFood(servingGrams: servingGrams);
      _extraNutrients = extraNutrients;
      _foodId = foodId;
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
        foodId: saved.id,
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
    final item = MealItem(
      id: widget.id,
      name: _nameCtrl.text.trim(),
      calories: _caloriesCtrl.number!,
      protein: _proteinCtrl.number ?? 0,
      carbs: _carbsCtrl.number ?? 0,
      fat: _fatCtrl.number ?? 0,
      quantity: _quantity!,
      extraNutrients: _extraNutrients,
      servingGrams: _quantityCtrl.servingGrams,
    );
    Navigator.pop<FoodEntry>(context, (item: item, foodId: _foodId));
  }

  Widget _buildRemaining(Widget Function(Nutrients adding) remaining) =>
      ListenableBuilder(
        listenable: Listenable.merge([
          _caloriesCtrl,
          _proteinCtrl,
          _carbsCtrl,
          _fatCtrl,
          _quantityCtrl,
        ]),
        builder: (_, _) {
          final servings = max(0.0, _quantity ?? 0.0);
          return remaining((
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
          if (widget.remaining case final remaining?)
            _buildRemaining(remaining),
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
                    widget.title,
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
            FieldRow(
              children: [
                DecimalField(controller: _proteinCtrl, label: l10n.proteinG),
                DecimalField(controller: _carbsCtrl, label: l10n.carbsG),
                DecimalField(controller: _fatCtrl, label: l10n.fatG),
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
