// The platform interface comes with shared_preferences and is only needed here.
// ignore_for_file: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// SharedPreferences as Android keeps them: a value that could not be written
/// stays in memory, and the next write that succeeds takes it to the disk.
class PhonePrefs extends InMemorySharedPreferencesStore {
  PhonePrefs._(this._memory) : _disk = Map.of(_memory), super.empty();

  /// Takes the place of the mock. Call before creating the app.
  factory PhonePrefs.install([Map<String, Object> disk = const {}]) {
    SharedPreferences.setMockInitialValues({});
    final prefs = PhonePrefs._(Map.of(disk));
    SharedPreferencesStorePlatform.instance = prefs;
    return prefs;
  }

  final Map<String, Object> _memory;
  Map<String, Object> _disk;

  /// Whether the write of a key fails. Asked once for every write, in order.
  bool Function(String key) fails = (_) => false;

  /// What is left after the app has been closed.
  Map<String, Object> get disk => Map.of(_disk);

  Future<bool> _commit(String key) async {
    final failed = fails(key.replaceFirst('flutter.', ''));
    // Not a timer: those stand still in widget tests.
    await Future<void>.value();
    if (failed) return false;
    _disk = Map.of(_memory);
    return true;
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    _memory[key] = value;
    return _commit(key);
  }

  @override
  Future<bool> remove(String key) {
    _memory.remove(key);
    return _commit(key);
  }

  @override
  Future<Map<String, Object>> getAll() async => Map.of(_memory);

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async => Map.of(_memory);
}
