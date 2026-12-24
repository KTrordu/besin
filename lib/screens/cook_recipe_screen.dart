import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/cooked_dish.dart';
import '../models/form_draft.dart';
import '../models/recipe.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';
import '../widgets/draft_form.dart';
import '../widgets/ingredient_amounts.dart';
import '../widgets/save_once.dart';
import '../widgets/weight_field.dart';

/// Records that a recipe was cooked, with the amounts used this time. The
/// weight and the number of bowls can also be filled in later.
class CookRecipeScreen extends StatefulWidget {
  const CookRecipeScreen({super.key, required this.recipe});

  final Recipe recipe;

  @override
  State<CookRecipeScreen> createState() => _CookRecipeScreenState();
}

class _CookRecipeScreenState extends State<CookRecipeScreen>
    with SaveOnce, DraftForm {
  late final _amounts = IngredientAmounts(widget.recipe.ingredients);
  late final _bowls = QuantityController(quantity: widget.recipe.servings);
  final _weight = WeightController();

  @override
  void initState() {
    super.initState();
    final controllers = [..._amounts.controllers, _bowls, _weight];
    startDraft(
      DraftKind.cook,
      recordId: widget.recipe.id,
      controllers: controllers,
    );
    for (final c in controllers) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  Map<String, dynamic> captureDraft() => {
    'name': widget.recipe.name,
    'quantities': _amounts.toJson(),
    'weight': _weight.toJson(),
    'bowls': _bowls.toJson(),
  };

  @override
  void applyDraft(Map<String, dynamic> state) {
    _amounts.restore(state['quantities']);
    _weight.restore(
      state['weight'],
      context.read<FoodLibraryProvider>().vessels,
    );
    _bowls.restore(state['bowls']);
  }

  @override
  void dispose() {
    _amounts.dispose();
    _bowls.dispose();
    _weight.dispose();
    super.dispose();
  }

  bool get _bowlsAreWrong =>
      _bowls.text.trim().isNotEmpty && _bowls.usable == null;

  Future<void> _save() async {
    final net = _weight.net;
    await context.read<FoodLibraryProvider>().addDish(
      CookedDish(
        id: draftNewId,
        name: widget.recipe.name,
        ingredients: [
          for (final (ing, quantity) in _amounts.used)
            ing.copyWith(quantity: quantity),
        ],
        cookedAt: DateTime.now(),
        weight: net == null ? null : (grams: net, part: 1),
        bowls: _bowls.usable,
      ),
    );
    await finishDraft();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.titleSmall?.copyWith(
      color: Theme.of(context).colorScheme.primary,
    );
    return draftScope(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.cookRecipe)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            buildDraftBanner(),
            Text(widget.recipe.name, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(l10n.cookHint, style: textTheme.bodySmall),
            const SizedBox(height: 16),
            Text(l10n.ingredients, style: titleStyle),
            const SizedBox(height: 8),
            for (var i = 0; i < widget.recipe.ingredients.length; i++)
              IngredientAmountRow(amounts: _amounts, index: i),
            const SizedBox(height: 8),
            TotalCard(total: _amounts.total),
            const SizedBox(height: 16),
            Text(l10n.cookedWeight, style: titleStyle),
            const SizedBox(height: 12),
            WeightField(controller: _weight, helperText: l10n.cookedWeightHint),
            const SizedBox(height: 16),
            BowlsField(controller: _bowls, isWrong: _bowlsAreWrong),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed:
                  !_amounts.canBeSaved || _weight.isWrong || _bowlsAreWrong
                  ? null
                  : () => saveOnce(_save),
              icon: const Icon(Icons.soup_kitchen_outlined),
              label: Text(l10n.save),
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

/// How many bowls a whole dish makes; may stay empty.
class BowlsField extends StatelessWidget {
  const BowlsField({
    super.key,
    required this.controller,
    required this.isWrong,
  });

  final QuantityController controller;
  final bool isWrong;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: l10n.bowlsMade,
        helperText: l10n.bowlsMadeHint,
        helperMaxLines: 4,
        errorText: isWrong ? l10n.invalidValue : null,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
