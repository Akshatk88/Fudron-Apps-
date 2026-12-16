import 'dart:async';

/// Runs an async task so overlapping calls never run it side by side.
class CoalescedTask {
  CoalescedTask(this._task);

  final Future<void> Function() _task;
  Future<void>? _running;
  bool _again = false;

  bool get isRunning => _running != null;

  Future<void> call() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final done = Completer<void>();
    _running = done.future;
    _loop(done);
    return done.future;
  }

  Future<void> _loop(Completer<void> done) async {
    try {
      do {
        _again = false;
        await _task();
      } while (_again);
      _running = null;
      done.complete();
    } catch (e, st) {
      _running = null;
      _again = false;
      done.completeError(e, st);
    }
  }
}

/// [items] without repeats of the same [idOf], keeping the first of each.
List<T> dedupeById<T>(Iterable<T> items, String Function(T item) idOf) {
  final seen = <String>{};
  return [
    for (final item in items)
      if (idOf(item).isEmpty || seen.add(idOf(item))) item,
  ];
}
