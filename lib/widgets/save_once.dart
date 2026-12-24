import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'save_warning.dart';

/// For forms that close themselves after saving: ignores further taps while
/// the first one is still being saved.
mixin SaveOnce<T extends StatefulWidget> on State<T> {
  bool _saving = false;

  /// Runs [save] unless one has already started. It can be repeated only if
  /// [confirm] returned false, so that nothing was saved, or if it failed,
  /// which the user is told.
  Future<void> saveOnce(
    Future<void> Function() save, {
    Future<bool> Function()? confirm,
  }) async {
    if (_saving) return;
    _saving = true;
    try {
      if (confirm != null && !await confirm()) {
        _saving = false;
        return;
      }
      await save();
    } catch (_) {
      _saving = false;
      if (!mounted) rethrow;
      await showSaveError(context, AppLocalizations.of(context)!.saveFailed);
    }
  }
}
