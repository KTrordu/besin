import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

/// Tells the user when a change could not be saved. Create it before waiting
/// for anything: the widget that asked may be gone afterwards.
class SaveWarning {
  SaveWarning.of(BuildContext context)
    : _messenger = ScaffoldMessenger.of(context),
      _message = AppLocalizations.of(context)!.changeNotSaved;

  final ScaffoldMessengerState _messenger;
  final String _message;

  /// Runs [save] and returns whether it succeeded.
  Future<bool> run(Future<void> Function() save) async {
    try {
      await save();
      return true;
    } catch (_) {
      if (_messenger.mounted) {
        _messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(_message)));
      }
      return false;
    }
  }
}

/// A message to confirm. For forms and sheets, which would hide a snack bar.
Future<void> showSaveError(BuildContext context, String message) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
