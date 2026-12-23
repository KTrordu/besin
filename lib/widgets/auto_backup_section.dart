import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/auto_backup_state.dart';
import '../providers/auto_backup_provider.dart';
import '../services/backup_folder.dart';

String _describe(BackupProblem problem, AppLocalizations l10n) =>
    switch (problem) {
      BackupProblem.folderMissing => l10n.backupFolderMissing,
      BackupProblem.permissionLost => l10n.backupPermissionLost,
      BackupProblem.noSpace => l10n.backupNoSpace,
      BackupProblem.notVerified => l10n.backupNotVerified,
      BackupProblem.noPicker => l10n.backupNoPicker,
      BackupProblem.other => l10n.backupOtherProblem,
    };

/// The automatic backup card in the settings.
class AutoBackupSection extends StatelessWidget {
  const AutoBackupSection({super.key});

  void _show(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _report(BuildContext context, AutoBackupResult result) {
    final l10n = AppLocalizations.of(context)!;
    final text = switch (result) {
      AutoBackupResult.done => l10n.autoBackupDone,
      AutoBackupResult.noRecords => l10n.autoBackupNoRecords,
      // The card shows the reason, but may be scrolled out of view.
      AutoBackupResult.failed => _describe(
        context.read<AutoBackupProvider>().problem ?? BackupProblem.other,
        l10n,
      ),
      AutoBackupResult.skipped => l10n.backupOtherProblem,
    };
    _show(context, text);
  }

  Future<void> _chooseFolder(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.read<AutoBackupProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.chooseBackupFolder),
        content: Text(l10n.chooseBackupFolderHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.chooseBackupFolder),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final result = await provider.chooseFolder();
      if (result != null && context.mounted) _report(context, result);
    } on BackupFolderException catch (e) {
      if (context.mounted) _show(context, _describe(e.problem, l10n));
    }
  }

  Future<void> _backUpNow(BuildContext context) async {
    final result = await context.read<AutoBackupProvider>().backUpNow();
    if (context.mounted) _report(context, result);
  }

  Future<void> _shareLast(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final found = await context.read<AutoBackupProvider>().shareLast();
      if (!found && context.mounted) _show(context, l10n.autoBackupNone);
    } on BackupFolderException catch (e) {
      if (context.mounted) _show(context, _describe(e.problem, l10n));
    } catch (e) {
      if (context.mounted) _show(context, l10n.exportFailed(e.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<AutoBackupProvider>();
    final isRunning = provider.isRunning;
    final last = provider.lastSuccess;
    final problem = provider.problem;

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(l10n.autoBackup),
            subtitle: Text(l10n.autoBackupSub),
            value: provider.isOn,
            onChanged: isRunning
                ? null
                : (on) => on ? _chooseFolder(context) : provider.turnOff(),
          ),
          if (provider.isOn) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(l10n.backupFolder),
              subtitle: Text(provider.folderName ?? ''),
            ),
            ListTile(
              leading: const Icon(Icons.event_available_outlined),
              title: Text(l10n.lastAutoBackup),
              subtitle: Text(
                last == null
                    ? l10n.autoBackupNone
                    : DateFormat.yMMMMd(
                        l10n.localeName,
                      ).addPattern('HH:mm').format(last),
              ),
            ),
            if (problem != null)
              ListTile(
                leading: Icon(Icons.error_outline, color: cs.error),
                title: Text(
                  l10n.autoBackupFailed,
                  style: TextStyle(color: cs.error),
                ),
                subtitle: Text(_describe(problem, l10n)),
              ),
            ListTile(
              leading: const Icon(Icons.drive_folder_upload_outlined),
              title: Text(l10n.chooseBackupFolderAgain),
              enabled: !isRunning,
              onTap: () => _chooseFolder(context),
            ),
            const Divider(height: 1),
            ListTile(
              leading: isRunning
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.backup_outlined),
              title: Text(isRunning ? l10n.backingUp : l10n.backUpNow),
              enabled: !isRunning,
              onTap: () => _backUpNow(context),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(l10n.shareLastBackup),
              subtitle: Text(l10n.shareLastBackupHint),
              enabled: !isRunning,
              onTap: () => _shareLast(context),
            ),
          ],
        ],
      ),
    );
  }
}

/// On the Today screen: there has been no automatic backup for days.
class AutoBackupWarning extends StatelessWidget {
  const AutoBackupWarning({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AutoBackupProvider>();
    if (!provider.showsWarning) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Card(
        margin: EdgeInsets.zero,
        color: cs.errorContainer,
        child: ListTile(
          textColor: cs.onErrorContainer,
          iconColor: cs.onErrorContainer,
          leading: const Icon(Icons.backup_outlined),
          title: Text(l10n.autoBackupWarning),
          subtitle: Text(
            '${_describe(provider.problem!, l10n)} '
            '${l10n.autoBackupWarningHint}',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: provider.closeWarning,
          ),
        ),
      ),
    );
  }
}
