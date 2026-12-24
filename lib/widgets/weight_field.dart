import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/vessel.dart';
import '../providers/food_library_provider.dart';
import '../screens/vessels_screen.dart';
import '../utils/number_input.dart';
import 'scale_difference.dart';

/// A weight read from the scale: the net grams, or the total together with the
/// [vessel] that was on the scale.
class WeightController extends ChangeNotifier {
  WeightController() {
    reading.addListener(notifyListeners);
  }

  final DecimalController reading = DecimalController();
  Vessel? _vessel;

  Vessel? get vessel => _vessel;
  set vessel(Vessel? value) {
    _vessel = value;
    notifyListeners();
  }

  /// What the food alone weighs. Null unless that is a possible weight.
  double? get net {
    final total = reading.number;
    if (total == null) return null;
    final grams = total - (_vessel?.grams ?? 0);
    return grams > 0 && grams <= QuantityController.maxGrams ? grams : null;
  }

  bool get isEmpty => reading.text.trim().isEmpty;

  /// Something is typed that is not a weight.
  bool get isWrong => !isEmpty && net == null;

  /// Sets net grams, whatever vessel was chosen.
  void setNet(double grams) {
    _vessel = null;
    reading.number = grams;
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
    'reading': reading.toJson(),
    'vessel': _vessel?.toJson(),
  };

  /// A vessel that was corrected since then has its new weight, one that was
  /// deleted the weight it had: without it the total would pass for net grams.
  void restore(Object? json, List<Vessel> vessels) {
    final saved = json as Map<String, dynamic>;
    final vessel = saved['vessel'] as Map<String, dynamic>?;
    _vessel = vessel == null
        ? null
        : _current(Vessel.fromJson(vessel), vessels);
    reading.restore(saved['reading']);
    notifyListeners();
  }

  /// Call when the vessels may have been edited.
  void refresh(List<Vessel> vessels) {
    if (_vessel case final chosen?) vessel = _current(chosen, vessels);
  }

  static Vessel _current(Vessel vessel, List<Vessel> vessels) =>
      vessels.where((v) => v.id == vessel.id).firstOrNull ?? vessel;

  @override
  void dispose() {
    reading.dispose();
    super.dispose();
  }
}

/// Asks for a weight. With a vessel it takes the total on the scale and shows
/// the net grams below.
class WeightField extends StatelessWidget {
  const WeightField({
    super.key,
    required this.controller,
    this.helperText,
    this.errorText,
    this.hasDifference = false,
  });

  final WeightController controller;

  /// Shown until something is typed.
  final String? helperText;

  /// A problem with the net grams that only the form knows about.
  final String? errorText;

  /// Whether the grams can also come from two readings of the scale.
  final bool hasDifference;

  Future<void> _manage(BuildContext context) async {
    final library = context.read<FoodLibraryProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const VesselsScreen()),
    );
    if (context.mounted) controller.refresh(library.vessels);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vessels = context.watch<FoodLibraryProvider>().vessels;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final vessel = controller.vessel;
        final net = controller.net;
        final total = controller.reading.number;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    // Rebuilt for a value that did not come from the menu.
                    key: ValueKey((vessel?.id, vessels.length)),
                    initialValue: vessel?.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.vessel,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String?>(child: Text(l10n.noVessel)),
                      for (final v in [
                        ...vessels,
                        // Deleted while it was chosen here.
                        if (vessel != null &&
                            !vessels.any((v) => v.id == vessel.id))
                          vessel,
                      ])
                        DropdownMenuItem<String?>(
                          value: v.id,
                          child: Text(
                            '${v.name} · ${formatNutrient(v.grams)} g',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      if (id == vessel?.id) return;
                      controller.vessel = vessels
                          .where((v) => v.id == id)
                          .firstOrNull;
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: l10n.vessels,
                  onPressed: () => _manage(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller.reading,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: vessel == null ? l10n.netGrams : l10n.scaleTotal,
                helperText: controller.isEmpty
                    ? helperText
                    : net == null || vessel == null
                    ? null
                    : l10n.netResult(formatNutrient(net)),
                helperMaxLines: 3,
                errorText: controller.isWrong
                    ? vessel != null && total != null && total <= vessel.grams
                          ? l10n.belowVessel(formatNutrient(vessel.grams))
                          : l10n.invalidValue
                    : errorText,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
                suffixIcon: hasDifference
                    ? ScaleDifferenceButton(onGrams: controller.setNet)
                    : null,
              ),
            ),
          ],
        );
      },
    );
  }
}
