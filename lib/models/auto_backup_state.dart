/// Why the last automatic backup failed. Stored by name.
enum BackupProblem {
  /// The chosen folder no longer exists.
  folderMissing,

  /// Android no longer lets the app into the folder.
  permissionLost,
  noSpace,

  /// The file read back differs from what was written.
  notVerified,

  /// The phone has no folder picker.
  noPicker,
  other,
}

/// What this phone remembers about its automatic backups.
class AutoBackupState {
  const AutoBackupState({
    this.folderUri,
    this.folderName,
    this.lastSuccess,
    this.lastFile,
    this.problem,
    this.waitingSince,
    this.warningClosedAt,
    this.unverified = const {},
  });

  /// Null while automatic backup is off.
  final String? folderUri;
  final String? folderName;

  final DateTime? lastSuccess;
  final String? lastFile;

  /// Null when the last attempt succeeded.
  final BackupProblem? problem;

  /// The last success, or when automatic backup was turned on. The warning on
  /// the Today screen counts from here.
  final DateTime? waitingSince;
  final DateTime? warningClosedAt;

  /// Files that were started but never verified, for example because the app
  /// was closed while writing. They never count as backups.
  final Set<String> unverified;

  bool get isOn => folderUri != null;

  AutoBackupState failed(BackupProblem problem, DateTime now) =>
      AutoBackupState(
        folderUri: folderUri,
        folderName: folderName,
        lastSuccess: lastSuccess,
        lastFile: lastFile,
        problem: problem,
        // A clock that was set back must not postpone the warning.
        waitingSince: waitingSince == null || now.isBefore(waitingSince!)
            ? now
            : waitingSince,
        warningClosedAt: warningClosedAt,
        unverified: unverified,
      );

  AutoBackupState succeeded(String file, DateTime now) => AutoBackupState(
    folderUri: folderUri,
    folderName: folderName,
    lastSuccess: now,
    lastFile: file,
    waitingSince: now,
    unverified: unverified.difference({file}),
  );

  AutoBackupState withUnverified(Set<String> files) => AutoBackupState(
    folderUri: folderUri,
    folderName: folderName,
    lastSuccess: lastSuccess,
    lastFile: lastFile,
    problem: problem,
    waitingSince: waitingSince,
    warningClosedAt: warningClosedAt,
    unverified: files,
  );

  AutoBackupState withWarningClosed(DateTime now) => AutoBackupState(
    folderUri: folderUri,
    folderName: folderName,
    lastSuccess: lastSuccess,
    lastFile: lastFile,
    problem: problem,
    waitingSince: waitingSince,
    warningClosedAt: now,
    unverified: unverified,
  );

  /// Another folder starts without a last backup; choosing the same one again
  /// keeps it.
  AutoBackupState withFolder(String uri, String name, DateTime now) {
    final same = uri == folderUri;
    return AutoBackupState(
      folderUri: uri,
      folderName: name,
      lastSuccess: same ? lastSuccess : null,
      lastFile: same ? lastFile : null,
      waitingSince: waitingSince ?? now,
      warningClosedAt: warningClosedAt,
      unverified: unverified,
    );
  }

  Map<String, dynamic> toJson() => {
    'folderUri': folderUri,
    'folderName': folderName,
    'lastSuccess': lastSuccess?.millisecondsSinceEpoch,
    'lastFile': lastFile,
    'problem': problem?.name,
    'waitingSince': waitingSince?.millisecondsSinceEpoch,
    'warningClosedAt': warningClosedAt?.millisecondsSinceEpoch,
    'unverified': unverified.toList(),
  };

  factory AutoBackupState.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) => switch (json[key]) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    };
    final problem = json['problem'] as String?;
    return AutoBackupState(
      folderUri: json['folderUri'] as String?,
      folderName: json['folderName'] as String?,
      lastSuccess: time('lastSuccess'),
      lastFile: json['lastFile'] as String?,
      problem: problem == null
          ? null
          : BackupProblem.values.asNameMap()[problem] ?? BackupProblem.other,
      waitingSince: time('waitingSince'),
      warningClosedAt: time('warningClosedAt'),
      unverified: {
        ...(json['unverified'] as List<dynamic>? ?? const []).cast<String>(),
      },
    );
  }
}
