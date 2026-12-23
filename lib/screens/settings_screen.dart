import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/app_localizations.dart';
import '../models/daily_log.dart';
import '../providers/auto_backup_provider.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../providers/restore_backup.dart';
import '../providers/workout_provider.dart';
import '../services/csv_export.dart';
import '../services/storage_service.dart'
    show BackupTooNewException, SafetyCopy;
import '../theme/app_colors.dart';
import '../utils/number_input.dart';
import '../widgets/auto_backup_section.dart';
import 'weight_history_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _caloriesCtrl = DecimalController();
  final _proteinCtrl = DecimalController();
  final _carbsCtrl = DecimalController();
  final _fatCtrl = DecimalController();
  final _waterGoalCtrl = DecimalController();
  final _waterGlassCtrl = DecimalController();
  final _weightCtrl = DecimalController();
  final _customNutrientCtrl = TextEditingController();

  bool _goalsSaved = false;
  bool _weightSaved = false;
  bool _isExporting = false;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  double? _streakThresholdDraft;

  /// Null until the documents folder has been read.
  List<SafetyCopy>? _safetyCopies;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<NutritionProvider>(context, listen: false);
    _fillGoals(provider);

    final weights = provider.weightLogs;
    if (weights.isNotEmpty) {
      _weightCtrl.number = weights.last.weightKg;
    }
    _loadSafetyCopies();
  }

  void _fillGoals(NutritionProvider provider) {
    final goals = provider.defaultGoals;
    _caloriesCtrl.number = goals.calories;
    _proteinCtrl.number = goals.protein;
    _carbsCtrl.number = goals.carbs;
    _fatCtrl.number = goals.fat;
    _waterGoalCtrl.number = provider.waterGoalMl.toDouble();
    _waterGlassCtrl.number = provider.waterGlassMl.toDouble();
  }

  Future<void> _loadSafetyCopies() async {
    try {
      final copies = await context.read<NutritionProvider>().listSafetyCopies();
      if (mounted) setState(() => _safetyCopies = copies);
    } catch (e) {
      debugPrint('Safety copies could not be listed: $e');
    }
  }

  @override
  void dispose() {
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _waterGoalCtrl.dispose();
    _waterGlassCtrl.dispose();
    _weightCtrl.dispose();
    _customNutrientCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveGoals() async {
    if (!_formKey.currentState!.validate()) return;
    final goals = DailyGoals(
      calories: _caloriesCtrl.number!,
      protein: _proteinCtrl.number!,
      carbs: _carbsCtrl.number!,
      fat: _fatCtrl.number!,
    );
    final provider = context.read<NutritionProvider>();
    try {
      await provider.updateWaterSettings(
        goalMl: _waterGoalCtrl.number!.toInt(),
        glassMl: _waterGlassCtrl.number!.toInt(),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.changeNotSaved),
        ),
      );
      return;
    }
    await provider.updateDefaultGoals(goals);
    if (!mounted) return;
    setState(() => _goalsSaved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _goalsSaved = false);
    });
  }

  Future<void> _exportCsv() async {
    setState(() => _isExporting = true);
    try {
      final provider = context.read<NutritionProvider>();
      final l10n = AppLocalizations.of(context)!;
      final csv = buildCsv(provider.allDailyLogs, l10n);

      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final file = File('${dir.path}/besin_export_$stamp.csv');
      await file.writeAsString(csv);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject: l10n.csvShareSubject,
      );
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.exportFailed(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportBackupJson() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isBackingUp = true);
    try {
      await context.read<NutritionProvider>().exportBackup();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.backupSuccess)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.backupFailed(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  Future<bool> _confirmRestore(String body) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.restoreConfirmTitle),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    return mounted && confirmed == true;
  }

  Future<void> _importBackupJson() async {
    final l10n = AppLocalizations.of(context)!;
    if (!await _confirmRestore(l10n.restoreConfirmBody)) return;

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreFailed(e.toString()))),
        );
      }
      return;
    }

    if (!mounted) return;
    if (result == null || result.files.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.restorePickCancelled)),
      );
      return;
    }

    final picked = result.files.first;
    await _restore(() async {
      if (picked.bytes != null) return utf8.decode(picked.bytes!);
      if (picked.path != null) return File(picked.path!).readAsString();
      throw const FormatException('cannot_read_file');
    });
  }

  Future<void> _restoreSafetyCopy(SafetyCopy copy) async {
    final l10n = AppLocalizations.of(context)!;
    final date = _formatCopyDate(copy.createdAt);
    if (!await _confirmRestore(l10n.restoreCopyConfirm(date))) return;
    await _restore(copy.file.readAsString);
  }

  Future<void> _shareSafetyCopy(SafetyCopy copy) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await context.read<NutritionProvider>().shareSafetyCopy(copy);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.exportFailed(e.toString()))),
      );
    }
  }

  String _formatCopyDate(DateTime date) => DateFormat.yMMMMd(
    Localizations.localeOf(context).languageCode,
  ).addPattern('HH:mm').format(date);

  /// Restores the backup returned by [readContent] and reports the result.
  Future<void> _restore(Future<String> Function() readContent) async {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.read<NutritionProvider>();
    final library = context.read<FoodLibraryProvider>();
    final workout = context.read<WorkoutProvider>();
    final navigator = Navigator.of(context, rootNavigator: true);

    setState(() => _isRestoring = true);
    // Block the whole app meanwhile: anything saved before the providers are
    // reloaded would overwrite the restored data.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    try {
      await restoreBackup(
        await readContent(),
        nutrition: provider,
        library: library,
        workout: workout,
      );

      if (mounted) {
        // Sync form controllers with the newly restored goals / weight
        _fillGoals(provider);
        final weights = provider.weightLogs;
        _weightCtrl.number =
            weights.isNotEmpty ? weights.last.weightKg : null;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreSuccess)),
        );
      }
    } on BackupTooNewException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreTooNew)),
        );
      }
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreInvalidFormat)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.restoreFailed(e.toString()))),
        );
      }
    } finally {
      navigator.pop(); // the progress dialog
      if (mounted) {
        setState(() => _isRestoring = false);
        _loadSafetyCopies(); // a failed restore can leave a new copy too
      }
    }
  }

  Future<void> _saveWeight() async {
    final l10n = AppLocalizations.of(context)!;
    final value = _weightCtrl.number;
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.invalidWeightValue)),
      );
      return;
    }
    await context.read<NutritionProvider>().addOrUpdateWeight(value);
    if (!mounted) return;
    setState(() => _weightSaved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _weightSaved = false);
    });
  }

  Future<void> _openWeightHistory() async {
    final provider = context.read<NutritionProvider>();
    double? latest() => provider.weightLogs.lastOrNull?.weightKg;
    final before = latest();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const WeightHistoryScreen()),
    );
    if (mounted && latest() != before) _weightCtrl.number = latest();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(l10n.settings),
            centerTitle: false,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.flag_outlined,
                      title: l10n.dailyGoals,
                    ),
                    const SizedBox(height: 12),
                    _buildGoalField(
                      _caloriesCtrl,
                      l10n.calorieGoal,
                      Icons.local_fire_department_outlined,
                      l10n,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildGoalField(
                            _proteinCtrl,
                            l10n.proteinG,
                            null,
                            l10n,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildGoalField(
                            _carbsCtrl,
                            l10n.carbsG,
                            null,
                            l10n,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildGoalField(
                            _fatCtrl,
                            l10n.fatG,
                            null,
                            l10n,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildGoalField(
                            _waterGoalCtrl,
                            l10n.waterGoalMl,
                            Icons.water_drop_outlined,
                            l10n,
                            range: (minWaterGoalMl, maxWaterGoalMl),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildGoalField(
                            _waterGlassCtrl,
                            l10n.waterGlassMl,
                            Icons.local_drink_outlined,
                            l10n,
                            range: (minWaterGlassMl, maxWaterGlassMl),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _saveGoals,
                      icon: Icon(
                        _goalsSaved ? Icons.check : Icons.save_outlined,
                      ),
                      label: Text(_goalsSaved ? l10n.saved : l10n.saveGoals),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionHeader(
                      icon: Icons.monitor_weight_outlined,
                      title: l10n.currentWeight,
                    ),
                    const SizedBox(height: 12),
                    _WeightCard(
                      controller: _weightCtrl,
                      onSave: _saveWeight,
                      onOpenHistory: _openWeightHistory,
                      saved: _weightSaved,
                      provider: context.watch<NutritionProvider>(),
                    ),
                    const SizedBox(height: 32),
                    _SectionHeader(
                      icon: Icons.tune_outlined,
                      title: l10n.appSettings,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: SwitchListTile(
                        contentPadding:
                            const EdgeInsets.fromLTRB(16, 4, 12, 4),
                        secondary:
                            const Icon(Icons.fitness_center_outlined),
                        title: Text(l10n.showWorkoutTracking),
                        subtitle: Text(l10n.showWorkoutTrackingSub),
                        value: context
                            .watch<NutritionProvider>()
                            .enableWorkoutTracking,
                        onChanged: (val) => context
                            .read<NutritionProvider>()
                            .setEnableWorkoutTracking(val),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              l10n.macrosToTrack,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary: const Icon(Icons.egg_outlined),
                            title: Text(l10n.protein),
                            value: context
                                .watch<NutritionProvider>()
                                .trackProtein,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setTrackProtein(val),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary: const Icon(Icons.grain_outlined),
                            title: Text(l10n.carbs),
                            value: context
                                .watch<NutritionProvider>()
                                .trackCarbs,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setTrackCarbs(val),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary:
                                const Icon(Icons.water_drop_outlined),
                            title: Text(l10n.fat),
                            value:
                                context.watch<NutritionProvider>().trackFat,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setTrackFat(val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CustomNutrientsCard(
                      provider: context.watch<NutritionProvider>(),
                      controller: _customNutrientCtrl,
                      onAdd: () async {
                        FocusScope.of(context).unfocus();
                        await context
                            .read<NutritionProvider>()
                            .addCustomNutrient(_customNutrientCtrl.text);
                        _customNutrientCtrl.clear();
                      },
                      onRemove: (name) => context
                          .read<NutritionProvider>()
                          .removeCustomNutrient(name),
                    ),
                    const SizedBox(height: 32),
                    _SectionHeader(
                      icon: Icons.local_fire_department_outlined,
                      title: l10n.streakRules,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.streakRulesSub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16, 12, 12, 4),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.streakFlexibility(
                                    ((_streakThresholdDraft ??
                                                context
                                                    .watch<NutritionProvider>()
                                                    .streakThreshold) *
                                            100)
                                        .round(),
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium,
                                ),
                                Slider(
                                  value: _streakThresholdDraft ??
                                      context
                                          .watch<NutritionProvider>()
                                          .streakThreshold,
                                  min: 0.50,
                                  max: 1.00,
                                  divisions: 10,
                                  label: l10n.streakFlexibility(
                                    ((_streakThresholdDraft ??
                                                context
                                                    .watch<NutritionProvider>()
                                                    .streakThreshold) *
                                            100)
                                        .round(),
                                  ),
                                  onChanged: (val) => setState(
                                      () => _streakThresholdDraft = val),
                                  onChangeEnd: (val) {
                                    setState(() =>
                                        _streakThresholdDraft = null);
                                    context
                                        .read<NutritionProvider>()
                                        .updateStreakThreshold(val);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary: const Icon(
                                Icons.local_fire_department_outlined),
                            title: Text(l10n.calorieGoalLabel),
                            subtitle: Text(l10n.calorieGoalRequired),
                            value: context
                                .watch<NutritionProvider>()
                                .streakRequireCalories,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setStreakRequireCalories(val),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary: const Icon(Icons.egg_outlined),
                            title: Text(l10n.proteinGoalLabel),
                            subtitle: Text(l10n.proteinGoalRequired),
                            value: context
                                .watch<NutritionProvider>()
                                .streakRequireProtein,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setStreakRequireProtein(val),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary: const Icon(Icons.grain_outlined),
                            title: Text(l10n.carbsGoalLabel),
                            subtitle: Text(l10n.carbsGoalRequired),
                            value: context
                                .watch<NutritionProvider>()
                                .streakRequireCarbs,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setStreakRequireCarbs(val),
                          ),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.fromLTRB(16, 0, 12, 0),
                            secondary:
                                const Icon(Icons.water_drop_outlined),
                            title: Text(l10n.fatGoalLabel),
                            subtitle: Text(l10n.fatGoalRequired),
                            value: context
                                .watch<NutritionProvider>()
                                .streakRequireFat,
                            onChanged: (val) => context
                                .read<NutritionProvider>()
                                .setStreakRequireFat(val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionHeader(
                      icon: Icons.storage_outlined,
                      title: l10n.dataManagement,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _isExporting ? null : _exportCsv,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.table_chart_outlined),
                      label: Text(
                        _isExporting ? l10n.exporting : l10n.exportCsv,
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: _isBackingUp
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.backup_outlined),
                            title: Text(
                              _isBackingUp
                                  ? l10n.backingUp
                                  : l10n.backupJson,
                            ),
                            subtitle: Text(l10n.backupJsonSub),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _isBackingUp ? null : _exportBackupJson,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: _isRestoring
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.restore_outlined),
                            title: Text(
                              _isRestoring
                                  ? l10n.restoring
                                  : l10n.restoreJson,
                            ),
                            subtitle: Text(l10n.restoreJsonSub),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _isRestoring ? null : _importBackupJson,
                          ),
                        ],
                      ),
                    ),
                    if (context.read<AutoBackupProvider>().isSupported) ...[
                      const SizedBox(height: 32),
                      _SectionHeader(
                        icon: Icons.event_repeat_outlined,
                        title: l10n.autoBackup,
                      ),
                      const SizedBox(height: 12),
                      const AutoBackupSection(),
                    ],
                    const SizedBox(height: 32),
                    _SectionHeader(
                      icon: Icons.history,
                      title: l10n.safetyCopies,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.safetyCopiesSub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (_safetyCopies case final copies?)
                      Card(
                        margin: EdgeInsets.zero,
                        child: Column(
                          children: [
                            if (copies.isEmpty)
                              ListTile(title: Text(l10n.noSafetyCopies)),
                            for (final copy in copies)
                              ListTile(
                                title: Text(_formatCopyDate(copy.createdAt)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.share_outlined),
                                      tooltip: l10n.shareCopy,
                                      onPressed: () => _shareSafetyCopy(copy),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.restore_outlined),
                                      tooltip: l10n.restoreCopy,
                                      onPressed: _isRestoring
                                          ? null
                                          : () => _restoreSafetyCopy(copy),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalField(
    TextEditingController ctrl,
    String label,
    IconData? icon,
    AppLocalizations l10n, {
    // Whole numbers within these limits; without it any positive number.
    (int, int)? range,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return l10n.cannotBeEmpty;
        final n = parseDecimal(v);
        if (n == null || n <= 0) return l10n.invalidValue;
        if (range case (final min, final max)
            when n < min || n > max || n != n.truncateToDouble()) {
          return l10n.valueBetween(min, max);
        }
        return null;
      },
    );
  }
}

// ──────────────────────────────────────────────────
// Sub-widgets
// ──────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({
    required this.controller,
    required this.onSave,
    required this.onOpenHistory,
    required this.saved,
    required this.provider,
  });

  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onOpenHistory;
  final bool saved;
  final NutritionProvider provider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final weights = provider.weightLogs;
    final lastWeight = weights.isNotEmpty
        ? '${weights.last.weightKg.toStringAsFixed(1)} kg'
        : '-';
    final firstWeight = weights.isNotEmpty
        ? '${weights.first.weightKg.toStringAsFixed(1)} kg'
        : '-';
    final diff = weights.length >= 2
        ? weights.last.weightKg - weights.first.weightKg
        : null;

    return Column(
      children: [
        if (weights.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatItem(label: l10n.startWeight, value: firstWeight),
                  _StatItem(label: l10n.currentWeightLabel, value: lastWeight),
                  if (diff != null)
                    _StatItem(
                      label: l10n.weightChange,
                      value:
                          '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} kg',
                      valueColor: diff <= 0
                          ? kSuccessColor
                          : Theme.of(context).colorScheme.error,
                    ),
                ],
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.todayWeight,
                  prefixIcon: const Icon(Icons.scale_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: onSave,
              icon: Icon(saved ? Icons.check : Icons.save_outlined),
              label: Text(saved ? l10n.saved : l10n.save),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 56),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onOpenHistory,
            icon: const Icon(Icons.history),
            label: Text(l10n.weightHistory),
          ),
        ),
      ],
    );
  }
}

class _CustomNutrientsCard extends StatelessWidget {
  const _CustomNutrientsCard({
    required this.provider,
    required this.controller,
    required this.onAdd,
    required this.onRemove,
  });

  final NutritionProvider provider;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final nutrients = provider.customNutrients;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.customNutrients,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: cs.primary,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.customNutrientsSub,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
            if (nutrients.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: nutrients
                    .map(
                      (n) => Chip(
                        label: Text(n),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () => onRemove(n),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.newNutrientHint,
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                    onSubmitted: (_) => onAdd(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(l10n.add),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
