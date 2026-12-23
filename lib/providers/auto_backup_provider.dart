import 'package:flutter/foundation.dart';
import '../models/auto_backup_state.dart';
import '../services/backup_folder.dart';
import '../services/storage_service.dart';
import '../utils/auto_backup_files.dart';

enum AutoBackupResult {
  done,
  failed,

  /// Nothing to back up yet. An empty backup would push out the good ones of
  /// an earlier installation.
  noRecords,

  /// Off, or a restore is writing right now.
  skipped,
}

/// Owns the automatic backup: when it runs, which files it writes and deletes,
/// and what is shown about it.
class AutoBackupProvider extends ChangeNotifier {
  AutoBackupProvider({
    required StorageService storage,
    BackupFolder folder = const AndroidBackupFolder(),
    DateTime Function() clock = DateTime.now,
  }) : _storage = storage,
       _folder = folder,
       _clock = clock;

  static const _interval = Duration(hours: 24);
  static const _warnAfter = Duration(days: 3);

  final StorageService _storage;
  final BackupFolder _folder;
  final DateTime Function() _clock;

  AutoBackupState _state = const AutoBackupState();
  Future<AutoBackupResult>? _running;
  bool _isPicking = false;

  /// The folder comes from an Android system API.
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isOn => isSupported && _state.isOn;
  bool get isRunning => _running != null;
  String? get folderName => _state.folderName;
  DateTime? get lastSuccess => _state.lastSuccess;
  BackupProblem? get problem => _state.problem;

  /// Whether the Today screen should warn: the last attempt failed and there
  /// has been no backup for 3 days. Closing the warning hides it for 3 more.
  bool get showsWarning {
    final since = _state.waitingSince;
    if (!isOn || _state.problem == null || since == null) return false;
    final now = _clock();
    if (now.difference(since) < _warnAfter) return false;
    final closed = _state.warningClosedAt;
    return closed == null ||
        now.isBefore(closed) ||
        now.difference(closed) >= _warnAfter;
  }

  /// Call after the data was loaded successfully. Nothing is ever backed up
  /// before.
  void init() {
    _state = _storage.loadAutoBackupState();
    notifyListeners();
  }

  /// Keeps the new state even if it does not reach the disk: the worst that
  /// follows is one more backup after the next start.
  Future<void> _update(AutoBackupState state) async {
    _state = state;
    notifyListeners();
    try {
      await _storage.saveAutoBackupState(state);
    } catch (e) {
      debugPrint('Automatic backup state could not be saved: $e');
    }
  }

  // ── Choosing the folder ───────────────────────

  /// Lets the user choose the folder, which turns automatic backup on, and
  /// makes the first backup there. Returns null when the user cancels.
  /// Throws a [BackupFolderException] when no folder could be chosen.
  Future<AutoBackupResult?> chooseFolder() async {
    if (_isPicking) return null;
    _isPicking = true;
    try {
      final picked = await _folder.pick();
      if (picked == null) return null;
      await _running;
      final previous = _state.folderUri;
      await _update(_state.withFolder(picked.uri, picked.name, _clock()));
      if (previous != null && previous != picked.uri) await _release(previous);
    } finally {
      _isPicking = false;
    }
    return backUpNow();
  }

  Future<void> turnOff() async {
    await _running;
    final uri = _state.folderUri;
    if (uri == null) return;
    await _update(AutoBackupState(unverified: _state.unverified));
    await _release(uri);
  }

  Future<void> _release(String uri) async {
    try {
      await _folder.release(uri);
    } on BackupFolderException catch (e) {
      debugPrint('Folder access could not be released: $e');
    }
  }

  Future<void> closeWarning() => _update(_state.withWarningClosed(_clock()));

  // ── Backing up ────────────────────────────────

  /// Call when the app opens or comes to the front.
  Future<void> backUpIfDue() async {
    if (!isOn || _isPicking || _running != null) return;
    final last = _state.lastSuccess;
    if (last != null) {
      final age = _clock().difference(last);
      // A negative age means that the clock was set back; waiting until it has
      // caught up could take years.
      if (!age.isNegative && age < _interval) return;
    }
    await backUpNow();
  }

  /// Never runs twice at once: a second call gets the result of the first.
  Future<AutoBackupResult> backUpNow() =>
      _running ??= _backUp().whenComplete(() {
        _running = null;
        notifyListeners();
      });

  Future<AutoBackupResult> _backUp() async {
    final folder = _state.folderUri;
    if (!isOn || folder == null || _storage.isRestoring) {
      return AutoBackupResult.skipped;
    }
    try {
      final backup = await _storage.encodeBackup();
      if (!backup.hasUserRecords) return AutoBackupResult.noRecords;
      notifyListeners(); // shows the progress
      await _writeVerified(folder, backup.bytes);
      return AutoBackupResult.done;
    } catch (e) {
      debugPrint('Automatic backup failed: $e');
      await _update(_state.failed(_problemOf(e), _clock()));
      return AutoBackupResult.failed;
    }
  }

  static BackupProblem _problemOf(Object error) =>
      error is BackupFolderException ? error.problem : BackupProblem.other;

  Future<List<FolderFile>> _backupsIn(String folder) async => [
    for (final file in await _folder.list(folder))
      if (isAutoBackupName(file.name)) file,
  ];

  Future<void> _writeVerified(String folder, Uint8List bytes) async {
    final existing = await _backupsIn(folder);
    final names = {for (final file in existing) file.name};
    final now = _clock();
    var time = now;
    while (names.contains(autoBackupName(time))) {
      time = time.add(const Duration(seconds: 1));
    }
    final name = autoBackupName(time);

    // Noted first: if the app is closed while writing, the half-written file
    // must not be taken for a backup later.
    await _update(
      _state.withUnverified({..._state.unverified.intersection(names), name}),
    );
    final file = await _folder.create(folder, name);
    if (file.name != name) {
      throw BackupFolderException(BackupProblem.other, 'named ${file.name}');
    }
    try {
      await _folder.write(file.uri, bytes);
      if (!listEquals(await _folder.read(file.uri), bytes)) {
        throw const BackupFolderException(BackupProblem.notVerified);
      }
    } catch (_) {
      await _tryDelete(file);
      rethrow;
    }

    final unverified = _state.unverified.difference({name});
    await _update(_state.succeeded(name, now));

    final outdated = {
      ...unverified,
      ...autoBackupsToDelete(names.difference(unverified), name),
    };
    for (final old in existing) {
      if (outdated.contains(old.name)) await _tryDelete(old);
    }
  }

  /// What stays behind is deleted after the next backup.
  Future<void> _tryDelete(FolderFile file) async {
    try {
      await _folder.delete(file.uri);
    } on BackupFolderException catch (e) {
      debugPrint('${file.name} could not be deleted: $e');
    }
  }

  // ── Sharing ───────────────────────────────────

  /// Opens the share sheet with the last backup. Returns false when the folder
  /// has none. Throws a [BackupFolderException] when it cannot be read.
  Future<bool> shareLast() async {
    await _running;
    final folder = _state.folderUri;
    if (folder == null) return false;
    final backups = [
      for (final file in await _backupsIn(folder))
        if (!_state.unverified.contains(file.name)) file,
    ]..sort((a, b) => b.name.compareTo(a.name));
    if (backups.isEmpty) return false;
    // By name, not by date: the clock may have been set back since the others.
    final last = backups.firstWhere(
      (file) => file.name == _state.lastFile,
      orElse: () => backups.first,
    );
    await _storage.shareBackupFile(last.name, await _folder.read(last.uri));
    return true;
  }
}
