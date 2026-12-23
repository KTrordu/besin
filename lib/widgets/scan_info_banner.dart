import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/open_food_facts_service.dart';

/// Tells what a barcode lookup filled in, or why it failed.
class ScanInfoBanner extends StatelessWidget {
  const ScanInfoBanner({
    super.key,
    required this.message,
    this.isError = false,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = isError ? cs.error : cs.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: cs.onSurface,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension FoodProductReference on FoodProduct {
  /// What the values refer to: 100 g or one serving.
  String referenceInfo(AppLocalizations l10n) => switch (referenceSize) {
    ReferenceSize.per100g => l10n.scanRefFromApi,
    ReferenceSize.perServing =>
      servingSizeLabel?.isNotEmpty == true
          ? l10n.scanRefFromServing(servingSizeLabel!)
          : l10n.scanRefFromServingGeneric,
  };
}
