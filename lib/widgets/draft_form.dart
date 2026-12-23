import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/form_draft.dart';
import '../providers/draft_provider.dart';
import '../providers/food_library_provider.dart';
import '../providers/nutrition_provider.dart';
import '../utils/number_input.dart';

TimeOfDay timeFromJson(Object? json) {
  final parts = json as List<dynamic>;
  return TimeOfDay(hour: parts[0] as int, minute: parts[1] as int);
}

Map<String, double> nutrientsFromJson(Object? json) => {
  for (final e in (json as Map<String, dynamic>).entries)
    e.key: (e.value as num).toDouble(),
};

/// Fills the fields of the custom nutrients. One that was removed from the
/// settings since then is ignored, and one that was added stays as it is.
void restoreExtraFields(
  Object? json,
  Iterable<String> activeKeys,
  DecimalController Function(String key) controllerOf,
) {
  final fields = json as Map<String, dynamic>;
  for (final key in activeKeys) {
    if (fields.containsKey(key)) controllerOf(key).restore(fields[key]);
  }
}

/// Keeps the contents of a form that is closed without saving, and fills them
/// in again the next time the same form opens.
///
/// Call [startDraft] at the end of initState, wrap the page in [draftScope],
/// show [buildDraftBanner] on top, and call [finishDraft] once the record is
/// safely stored. Every setState and every change of the given controllers
/// counts as a possible edit.
mixin DraftForm<T extends StatefulWidget> on State<T> {
  static const _delay = Duration(milliseconds: 500);

  late final DraftProvider _drafts;
  late final DraftKind _kind;
  late final DateTime? _draftDay;
  late final String? _recordId;
  late final Map<String, dynamic> _pristine;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _started = false;
  bool _finished = false;

  /// The state last handed to the provider, encoded; null when there is none.
  String? _kept;
  bool _restored = false;

  /// What "Clear" removed, for undoing it.
  ({String newId, Map<String, dynamic> state})? _cleared;

  /// The id for the record this form creates. It belongs to the draft, so that
  /// saving the same form again never creates a second record.
  late String draftNewId;

  /// Everything the user can change, safe for JSON.
  Map<String, dynamic> captureDraft();

  /// Puts back what [captureDraft] returned. May throw on a damaged state.
  void applyDraft(Map<String, dynamic> state);

  /// Called after [applyDraft] when that emptied the form instead of filling
  /// in a draft.
  void draftEmptied() {}

  static String _generateId() =>
      DateTime.now().microsecondsSinceEpoch.toString();

  void startDraft(
    DraftKind kind, {
    DateTime? day,
    String? recordId,
    required List<Listenable> controllers,
  }) {
    _drafts = context.read<DraftProvider>();
    _kind = kind;
    _draftDay = day;
    _recordId = recordId;
    draftNewId = _generateId();
    _pristine = captureDraft();

    final draft = _drafts[_key];
    if (draft != null &&
        DraftProvider.isSaved(
          draft,
          context.read<NutritionProvider>(),
          context.read<FoodLibraryProvider>(),
        )) {
      unawaited(_drafts.remove(_key));
    } else if (draft != null) {
      try {
        applyDraft(draft.state);
        draftNewId = draft.newId;
        _kept = jsonEncode(captureDraft());
        _restored = true;
      } catch (_) {
        applyDraft(_pristine);
        draftEmptied();
        unawaited(_drafts.remove(_key));
      }
    }
    for (final controller in controllers) {
      controller.addListener(draftChanged);
    }
    _lifecycle = AppLifecycleListener(
      onInactive: _flush,
      onHide: _flush,
      onPause: _flush,
    );
    _started = true;
  }

  String get _key => draftKey(_kind, day: _draftDay, recordId: _recordId);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    draftChanged();
  }

  void draftChanged() {
    if (!_started || _finished) return;
    _timer?.cancel();
    _timer = Timer(_delay, _flush);
  }

  /// Stores the current contents now. Returns whether a draft is kept: a form
  /// the user has not changed has none.
  Future<bool> _flush() async {
    _timer?.cancel();
    if (!_started || _finished) return false;
    final state = captureDraft();
    final encoded = jsonEncode(state);
    if (encoded == jsonEncode(_pristine)) {
      if (_kept != null) {
        _kept = null;
        await _drafts.remove(_key);
      }
      return false;
    }
    if (encoded == _kept) return true;
    _kept = encoded;
    final written = await _drafts.save(
      _kind,
      day: _draftDay,
      recordId: _recordId,
      newId: draftNewId,
      state: state,
    );
    // Try again at the next occasion.
    if (!written && _kept == encoded) _kept = '';
    return written;
  }

  /// The record is stored or deleted: forgets the draft for good.
  Future<void> finishDraft() async {
    _finished = true;
    _timer?.cancel();
    await _drafts.remove(_key);
  }

  @override
  void deactivate() {
    unawaited(_flush());
    super.deactivate();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_started) _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _onClosed() async {
    if (_finished) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context)!.draftKept;
    if (await _flush() && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Tells the user that the draft was kept when the page closes.
  Widget draftScope({required Widget child}) => PopScope<Object?>(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) unawaited(_onClosed());
    },
    child: child,
  );

  void _clear() {
    final removed = (newId: draftNewId, state: captureDraft());
    setState(() {
      applyDraft(_pristine);
      draftEmptied();
      draftNewId = _generateId();
      _restored = false;
      _cleared = removed;
    });
    unawaited(_flush());
  }

  void _undoClear() {
    final removed = _cleared!;
    setState(() {
      applyDraft(removed.state);
      draftNewId = removed.newId;
      _restored = true;
      _cleared = null;
    });
    unawaited(_flush());
  }

  /// Says that a draft was filled in, with a way to clear it. Inside the page
  /// rather than a snack bar, which would stay hidden behind a sheet.
  Widget buildDraftBanner() {
    if (!_restored && _cleared == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _restored ? l10n.draftRestored : l10n.draftCleared,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: cs.onSecondaryContainer,
                  ),
                ),
              ),
              TextButton(
                onPressed: _restored ? _clear : _undoClear,
                child: Text(_restored ? l10n.clearDraft : l10n.undo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
