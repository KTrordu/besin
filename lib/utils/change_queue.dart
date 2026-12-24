/// Runs changes one after the other, so that each starts from what the one
/// before it really left behind. A failed change does not stop the next.
///
/// A change must not wait for another [run] of the same queue.
class ChangeQueue {
  Future<void>? _last;

  /// Starts [change] at once when nothing else is running.
  Future<T> run<T>(Future<T> Function() change) {
    final previous = _last;
    final result = previous == null ? change() : previous.then((_) => change());
    final done = result.then<void>((_) {}, onError: (_) {});
    _last = done;
    done.whenComplete(() {
      if (identical(_last, done)) _last = null;
    });
    return result;
  }
}
