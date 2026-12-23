import 'package:flutter/services.dart';
import '../models/auto_backup_state.dart';

typedef PickedFolder = ({String uri, String name});

/// A file in the backup folder. [uri] identifies it, also for deletion.
typedef FolderFile = ({String uri, String name});

class BackupFolderException implements Exception {
  const BackupFolderException(this.problem, [this.details]);

  final BackupProblem problem;
  final String? details;

  @override
  String toString() => 'BackupFolderException(${problem.name}, $details)';
}

/// The folder the user chose for automatic backups. Every method throws a
/// [BackupFolderException] when the folder cannot be used.
abstract class BackupFolder {
  /// Opens the system folder picker and keeps the access to the chosen folder.
  /// Null when the user cancels.
  Future<PickedFolder?> pick();

  /// Gives up the access to [folderUri].
  Future<void> release(String folderUri);

  Future<List<FolderFile>> list(String folderUri);

  /// Creates an empty file. The system may give it another name than [name].
  Future<FolderFile> create(String folderUri, String name);
  Future<void> write(String fileUri, Uint8List bytes);
  Future<Uint8List> read(String fileUri);
  Future<void> delete(String fileUri);
}

/// Storage Access Framework, see `BackupFolderChannel.kt`.
class AndroidBackupFolder implements BackupFolder {
  const AndroidBackupFolder();

  static const _channel = MethodChannel('com.voxellence.besin/backup_folder');

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      final problem = switch (e.code) {
        'folder_missing' => BackupProblem.folderMissing,
        'permission_lost' => BackupProblem.permissionLost,
        'no_space' => BackupProblem.noSpace,
        'no_picker' => BackupProblem.noPicker,
        _ => BackupProblem.other,
      };
      throw BackupFolderException(problem, e.message);
    } on MissingPluginException catch (e) {
      throw BackupFolderException(BackupProblem.other, e.message);
    }
  }

  static FolderFile _entry(Object? map) {
    final entry = map! as Map<Object?, Object?>;
    return (uri: entry['uri']! as String, name: entry['name']! as String);
  }

  @override
  Future<PickedFolder?> pick() async {
    final picked = await _call<Object>('pick');
    return picked == null ? null : _entry(picked);
  }

  @override
  Future<void> release(String folderUri) =>
      _call<void>('release', {'uri': folderUri});

  @override
  Future<List<FolderFile>> list(String folderUri) async => [
    for (final entry
        in await _call<List<Object?>>('list', {'uri': folderUri}) ?? const [])
      _entry(entry),
  ];

  @override
  Future<FolderFile> create(String folderUri, String name) async =>
      _entry(await _call<Object>('create', {'uri': folderUri, 'name': name}));

  @override
  Future<void> write(String fileUri, Uint8List bytes) =>
      _call<void>('write', {'uri': fileUri, 'bytes': bytes});

  @override
  Future<Uint8List> read(String fileUri) async =>
      (await _call<Uint8List>('read', {'uri': fileUri}))!;

  @override
  Future<void> delete(String fileUri) =>
      _call<void>('delete', {'uri': fileUri});
}
