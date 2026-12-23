import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

/// For forms that close themselves after saving: ignores further taps while
/// the first one is still being saved.
mixin SaveOnce<T extends StatefulWidget> on State<T> {
  bool _saving = false;

  /// Runs [save] unless one has already started. It can be repeated only if it
  /// failed, which the user is told. A dialog, because a snack bar would stay
  /// hidden behind a sheet.
  Future<void> saveOnce(Future<void> Function() save) async {
    if (_saving) return;
    _saving = true;
    try {
      await save();
    } catch (_) {
      _saving = false;
      if (!mounted) rethrow;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(AppLocalizations.of(ctx)!.saveFailed),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      );
    }
  }
}
