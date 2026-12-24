import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/vessel.dart';
import '../providers/food_library_provider.dart';
import '../utils/number_input.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/decimal_field.dart';
import '../widgets/save_once.dart';
import '../widgets/save_warning.dart';

/// The pots and bowls whose empty weight is taken off when weighing.
class VesselsScreen extends StatelessWidget {
  const VesselsScreen({super.key});

  void _edit(BuildContext context, [Vessel? vessel]) => showDialog<void>(
    context: context,
    builder: (_) => _VesselDialog(vessel: vessel),
  );

  Future<void> _delete(BuildContext context, Vessel vessel) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirmDelete(
      context,
      title: l10n.deleteVessel,
      message: l10n.deleteVesselConfirm(vessel.name),
    );
    if (!confirmed || !context.mounted) return;
    final library = context.read<FoodLibraryProvider>();
    await SaveWarning.of(context).run(() => library.deleteVessel(vessel.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vessels = context.watch<FoodLibraryProvider>().vessels;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.vessels)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.vesselsHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          if (vessels.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(l10n.noVessels, textAlign: TextAlign.center),
            ),
          for (final vessel in vessels)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.soup_kitchen_outlined),
                title: Text(vessel.name),
                subtitle: Text('${formatNutrient(vessel.grams)} g'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: l10n.delete,
                  onPressed: () => _delete(context, vessel),
                ),
                onTap: () => _edit(context, vessel),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.addVessel),
          ),
        ],
      ),
    );
  }
}

class _VesselDialog extends StatefulWidget {
  const _VesselDialog({this.vessel});

  final Vessel? vessel;

  @override
  State<_VesselDialog> createState() => _VesselDialogState();
}

class _VesselDialogState extends State<_VesselDialog> with SaveOnce {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.vessel?.name);
  late final _grams = DecimalController(widget.vessel?.grams);

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await saveOnce(() async {
      await context.read<FoodLibraryProvider>().saveVessel(
        Vessel(
          id:
              widget.vessel?.id ??
              'vessel_${DateTime.now().microsecondsSinceEpoch}',
          name: _name.text.trim(),
          grams: _grams.number!,
        ),
      );
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.vessel == null ? l10n.addVessel : l10n.editVessel),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: widget.vessel == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.vesselName,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? l10n.fieldRequired(l10n.vesselName)
                  : null,
            ),
            const SizedBox(height: 12),
            DecimalField(
              controller: _grams,
              label: l10n.vesselWeight,
              emptyError: l10n.fieldRequired(l10n.vesselWeight),
              allowZero: false,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
