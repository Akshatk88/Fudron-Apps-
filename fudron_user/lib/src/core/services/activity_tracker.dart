import 'dart:async';

import 'package:flutter/foundation.dart';

import '../error/failures.dart';

/// Sends one batch to `POST /food/user/activity-events` as `{ events }`.
typedef ActivityBatchSender =
    Future<void> Function(List<Map<String, dynamic>> events);

/// Batched screen-view / app-event telemetry for the admin's user activity
/// view.
class ActivityTracker {
  ActivityTracker({
    required ActivityBatchSender send,
    String? platform,
    DateTime Function()? clock,
    this.interval = const Duration(seconds: 30),
    this.maxBatch = 50,
    this.maxQueue = 500,
    this.maxRequestsPerMinute = 20,
    this.maxRequestsPerFlush = 3,
    this.maxAttemptsPerBatch = 3,
    this.rateLimitBackoff = const Duration(seconds: 60),
    this.notFoundBackoff = const Duration(minutes: 10),
  }) : _send = send,
       _platform = platform,
       _clock = clock ?? DateTime.now;

  final ActivityBatchSender _send;
  final String? _platform;
  final DateTime Function() _clock;

  final Duration interval;
  final int maxBatch;

  /// Oldest events are dropped past this, so an offline session cannot grow the
  /// queue without bound.
  final int maxQueue;
  final int maxRequestsPerMinute;
  final int maxRequestsPerFlush;

  /// A batch that keeps failing (e.g. server error) is dropped after this many
  /// tries so it cannot block everything queued behind it.
  final int maxAttemptsPerBatch;
  final Duration rateLimitBackoff;

  /// The endpoint is missing on this server (404): stop hammering it.
  final Duration notFoundBackoff;

  final List<Map<String, dynamic>> _queue = [];
  final List<DateTime> _recentRequests = [];
  bool _signedIn = false;
  bool _flushing = false;
  String? _lastScreen;
  DateTime? _pausedUntil;
  int _failedAttempts = 0;
  Timer? _timer;

  @visibleForTesting
  List<Map<String, dynamic>> get pending => List.unmodifiable(_queue);

  bool get isSignedIn => _signedIn;

  /// Signing out drops whatever is queued: those events belong to the previous
  /// user and must not be sent with the next user's token.
  void setSignedIn(bool signedIn) {
    if (signedIn == _signedIn) return;
    _signedIn = signedIn;
    if (!signedIn) {
      _queue.clear();
      _lastScreen = null;
      _failedAttempts = 0;
    }
  }

  /// Starts the periodic flush.
  void start() {
    _timer ??= Timer.periodic(interval, (_) => unawaited(flush()));
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }

  /// Records a `screen_view` for [screen] — skipped when it repeats the
  /// previous one (the router re-notifies on rebuilds without a real change).
  void recordScreen(String screen) {
    final name = screen.trim();
    if (!_signedIn || name.isEmpty || name == _lastScreen) return;
    _lastScreen = name;
    record('screen_view', {'screen': name});
  }

  /// Queues any event.
  void record(String eventType, [Map<String, dynamic>? metadata]) {
    if (!_signedIn || eventType.isEmpty) return;
    _queue.add({
      'eventType': eventType,
      'metadata': {
        ...?metadata,
        // The server stamps createdAt when the batch arrives (up to one
        // interval later); keep the real moment alongside.
        'clientTime': _clock().toUtc().toIso8601String(),
      },
      if (_platform != null && _platform.isNotEmpty) 'platform': _platform,
    });
    final overflow = _queue.length - maxQueue;
    if (overflow > 0) _queue.removeRange(0, overflow);
  }

  bool _withinRateBudget(DateTime now) {
    _recentRequests.removeWhere(
      (t) => now.difference(t) >= const Duration(minutes: 1),
    );
    return _recentRequests.length < maxRequestsPerMinute;
  }

  /// Sends queued events.
  Future<void> flush() async {
    if (_flushing || !_signedIn || _queue.isEmpty) return;
    final pausedUntil = _pausedUntil;
    if (pausedUntil != null && _clock().isBefore(pausedUntil)) return;
    _flushing = true;
    try {
      var requests = 0;
      while (_signedIn &&
          _queue.isNotEmpty &&
          requests < maxRequestsPerFlush &&
          _withinRateBudget(_clock())) {
        final batch = _queue.take(maxBatch).toList();
        _recentRequests.add(_clock());
        requests++;
        try {
          await _send(batch);
          _failedAttempts = 0;
          _remove(batch);
        } on RateLimitFailure {
          _pausedUntil = _clock().add(rateLimitBackoff);
          return;
        } on ValidationFailure {
          // The server rejected this batch's shape; resending will not help.
          _failedAttempts = 0;
          _remove(batch);
        } on NotFoundFailure {
          _pausedUntil = _clock().add(notFoundBackoff);
          return;
        } catch (_) {
          // Offline, timeout, server error, auth hiccup: retry next tick, but
          // not forever.
          if (++_failedAttempts >= maxAttemptsPerBatch) {
            _failedAttempts = 0;
            _remove(batch);
          }
          return;
        }
      }
    } catch (_) {
      // Telemetry must never surface.
    } finally {
      _flushing = false;
    }
  }

  /// Removes exactly the sent events.
  void _remove(List<Map<String, dynamic>> batch) {
    final sent = Set<Map<String, dynamic>>.identity()..addAll(batch);
    _queue.removeWhere(sent.contains);
  }
}

/// `android` / `ios` / … as the backend's `platform` field expects.
String activityPlatformName() {
  if (kIsWeb) return 'web';
  return defaultTargetPlatform.name.toLowerCase();
}
