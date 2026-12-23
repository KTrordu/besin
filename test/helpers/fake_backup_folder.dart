import 'dart:async';
import 'dart:typed_data';
import 'package:kalori_takip/models/auto_backup_state.dart';
import 'package:kalori_takip/services/backup_folder.dart';

/// A backup folder in memory. File uris are `folder/name`.
class FakeBackupFolder implements BackupFolder {
  final Map<String, Uint8List> files = {};
  final List<String> deleted = [];
  final List<String> released = [];

  PickedFolder? nextPick = (uri: 'folder', name: 'Besin');

  /// Thrown by every access to the folder while set.
  BackupProblem? problem;
  BackupProblem? pickProblem;

  /// Thrown by [write] after half of the content was written.
  BackupProblem? writeProblem;

  /// Drops the second half of what is written without reporting an error.
  bool truncates = false;

  /// Leaves the half-written file behind, as if the app had been closed.
  bool failsToDelete = false;

  /// Holds [write] until completed.
  Completer<void>? gate;
  int writes = 0;

  Set<String> get names => files.keys.toSet();

  void put(String name, [List<int> bytes = const [1]]) =>
      files[name] = Uint8List.fromList(bytes);

  void _check() {
    if (problem case final problem?) throw BackupFolderException(problem);
  }

  static String _nameOf(String uri) => uri.substring(uri.indexOf('/') + 1);

  @override
  Future<PickedFolder?> pick() async {
    if (pickProblem case final problem?) throw BackupFolderException(problem);
    return nextPick;
  }

  @override
  Future<void> release(String folderUri) async => released.add(folderUri);

  @override
  Future<List<FolderFile>> list(String folderUri) async {
    _check();
    return [
      for (final name in files.keys) (uri: '$folderUri/$name', name: name),
    ];
  }

  @override
  Future<FolderFile> create(String folderUri, String name) async {
    _check();
    if (files.containsKey(name)) throw StateError('overwrites $name');
    files[name] = Uint8List(0);
    return (uri: '$folderUri/$name', name: name);
  }

  @override
  Future<void> write(String fileUri, Uint8List bytes) async {
    writes++;
    await gate?.future;
    final half = Uint8List.sublistView(bytes, 0, bytes.length ~/ 2);
    files[_nameOf(fileUri)] = truncates || writeProblem != null ? half : bytes;
    if (writeProblem case final problem?) throw BackupFolderException(problem);
  }

  @override
  Future<Uint8List> read(String fileUri) async {
    _check();
    return files[_nameOf(fileUri)]!;
  }

  @override
  Future<void> delete(String fileUri) async {
    if (failsToDelete) throw const BackupFolderException(BackupProblem.other);
    files.remove(_nameOf(fileUri));
    deleted.add(_nameOf(fileUri));
  }
}
