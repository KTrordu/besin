import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/weight_log.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';
import '../widgets/save_once.dart';
import '../widgets/save_warning.dart';

String _formatDate(BuildContext context, DateTime date) => DateFormat(
  'd MMMM yyyy',
  Localizations.localeOf(context).languageCode,
).format(date);

/// Every recorded weight, newest first. Any day up to today can be added,
/// corrected or deleted.
class WeightHistoryScreen extends StatelessWidget {
  const WeightHistoryScreen({super.key});

  Future<void> _edit(BuildContext context, [WeightLog? log]) =>
      showDialog<void>(
        context: context,
        builder: (_) => _WeightDialog(log: log),
      );

  Future<void> _delete(BuildContext context, WeightLog log) async {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.read<NutritionProvider>();
    final warning = SaveWarning.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteWeight),
        content: Text(l10n.deleteWeightConfirm(_formatDate(ctx, log.date))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await warning.run(() => provider.deleteWeight(log.date));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final logs = context
        .watch<NutritionProvider>()
        .weightLogs
        .reversed
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weightHistory)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addWeight),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: logs.length,
        itemBuilder: (context, i) {
          final log = logs[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${formatNutrient(log.weightKg)} kg'),
              subtitle: Text(_formatDate(context, log.date)),
              onTap: () => _edit(context, log),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.delete,
                onPressed: () => _delete(context, log),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Adds a weight, or corrects [log] when it is given.
class _WeightDialog extends StatefulWidget {
  const _WeightDialog({this.log});

  final WeightLog? log;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> with SaveOnce {
  final _formKey = GlobalKey<FormState>();
  late final _weightCtrl = DecimalController(widget.log?.weightKg);
  late DateTime _date =
      widget.log?.date ?? context.read<NutritionProvider>().today;

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = context.read<NutritionProvider>().today;
    final earliest = DateTime(2000);
    // A record can lie outside the range if the phone's clock was wrong.
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(earliest) ? _date : earliest,
      lastDate: _date.isAfter(today) ? _date : today,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await saveOnce(() async {
      await context.read<NutritionProvider>().saveWeight(
        _weightCtrl.number!,
        day: _date,
        replacing: widget.log?.date,
      );
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final original = widget.log?.date;
    final taken =
        !(original != null && DateUtils.isSameDay(original, _date)) &&
        context.watch<NutritionProvider>().weightLogs.any(
          (w) => DateUtils.isSameDay(w.date, _date),
        );
    return AlertDialog(
      title: Text(widget.log == null ? l10n.addWeight : l10n.editWeight),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _weightCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.bodyWeightKg,
                border: const OutlineInputBorder(),
              ),
              validator: (_) => (_weightCtrl.number ?? 0) > 0
                  ? null
                  : l10n.invalidWeightValue,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('weight_date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_formatDate(context, _date)),
            ),
            if (taken) ...[
              const SizedBox(height: 8),
              Text(
                l10n.weightDayTaken,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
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
