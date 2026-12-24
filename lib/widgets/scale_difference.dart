import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';

/// Opens a small calculator for two readings of the scale and hands their
/// difference to [onGrams].
class ScaleDifferenceButton extends StatelessWidget {
  const ScaleDifferenceButton({super.key, required this.onGrams});

  final ValueChanged<double> onGrams;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.scale_outlined, size: 20),
    tooltip: AppLocalizations.of(context)!.scaleDifference,
    onPressed: () async {
      final grams = await showDialog<double>(
        context: context,
        builder: (_) => const _ScaleDifferenceDialog(),
      );
      if (grams != null && context.mounted) onGrams(grams);
    },
  );
}

class _ScaleDifferenceDialog extends StatefulWidget {
  const _ScaleDifferenceDialog();

  @override
  State<_ScaleDifferenceDialog> createState() => _ScaleDifferenceDialogState();
}

class _ScaleDifferenceDialogState extends State<_ScaleDifferenceDialog> {
  final _before = DecimalController();
  final _after = DecimalController();

  @override
  void dispose() {
    _before.dispose();
    _after.dispose();
    super.dispose();
  }

  /// The order does not matter: food is added to a bowl or taken from a pot.
  double? get _difference {
    final before = _before.number;
    final after = _after.number;
    if (before == null || after == null || before < 0 || after < 0) return null;
    final difference = (before - after).abs();
    return difference > 0 && difference <= QuantityController.maxGrams
        ? difference
        : null;
  }

  Widget _field(DecimalController controller, String label) => TextField(
    controller: controller,
    autofocus: identical(controller, _before),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vessels = context.read<FoodLibraryProvider>().vessels;
    return ListenableBuilder(
      listenable: Listenable.merge([_before, _after]),
      builder: (context, _) {
        final difference = _difference;
        return AlertDialog(
          title: Text(l10n.scaleDifference),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.scaleDifferenceHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              // An empty bowl is a reading like any other.
              if (vessels.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    for (final v in vessels)
                      ActionChip(
                        label: Text('${v.name} · ${formatNutrient(v.grams)} g'),
                        onPressed: () => _before.number = v.grams,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              _field(_before, l10n.scaleBefore),
              const SizedBox(height: 12),
              _field(_after, l10n.scaleAfter),
              const SizedBox(height: 12),
              Text(
                l10n.differenceResult(
                  difference == null ? '–' : formatNutrient(difference),
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: difference == null
                  ? null
                  : () => Navigator.pop(context, difference),
              child: Text(l10n.useDifference),
            ),
          ],
        );
      },
    );
  }
}
