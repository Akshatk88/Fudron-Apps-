import 'dart:async';

/// Runs an async [task] one at a time without losing a request.
class CoalescingRunner {
  CoalescingRunner(
    this._task, {
    this.delay = const Duration(milliseconds: 300),
  });

  final Future<void> Function() _task;
  final Duration delay;

  Future<void>? _active;
  bool _dirty = false;
  Timer? _timer;
  bool _disposed = false;

  bool get isRunning => _active != null;

  Future<void> run() {
    if (_disposed) return Future<void>.value();
    final active = _active;
    if (active != null) {
      _dirty = true;
      return active;
    }
    return _active = _loop();
  }

  void schedule() {
    if (_disposed || _timer != null) return;
    _timer = Timer(delay, () {
      _timer = null;
      unawaited(run());
    });
  }

  Future<void> _loop() async {
    try {
      do {
        _dirty = false;
        await _task();
      } while (_dirty && !_disposed);
    } finally {
      _active = null;
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
