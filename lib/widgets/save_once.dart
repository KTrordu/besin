import 'package:flutter/widgets.dart';

/// For forms that close themselves after saving: ignores further taps while
/// the first one is still being saved.
mixin SaveOnce<T extends StatefulWidget> on State<T> {
  bool _saving = false;

  /// Runs [save] unless one has already started. It can be repeated only if it
  /// failed.
  Future<void> saveOnce(Future<void> Function() save) async {
    if (_saving) return;
    _saving = true;
    try {
      await save();
    } catch (_) {
      _saving = false;
      rethrow;
    }
  }
}
