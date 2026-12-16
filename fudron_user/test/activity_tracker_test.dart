import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/core/error/failures.dart';
import 'package:food_user_application/src/core/services/activity_tracker.dart';

void main() {
  late DateTime now;
  late List<List<Map<String, dynamic>>> batches;
  late Object? failWith;

  ActivityTracker build({int maxBatch = 50, int maxQueue = 500}) {
    return ActivityTracker(
      send: (events) async {
        if (failWith != null) throw failWith!;
        batches.add(events);
      },
      platform: 'android',
      clock: () => now,
      maxBatch: maxBatch,
      maxQueue: maxQueue,
    );
  }

  setUp(() {
    now = DateTime.utc(2026, 1, 1, 10);
    batches = [];
    failWith = null;
  });

  test('records nothing while signed out', () async {
    final t = build();
    t.recordScreen('/home');
    t.record('app_event', {'action': 'x'});
    await t.flush();
    expect(t.pending, isEmpty);
    expect(batches, isEmpty);
  });

  test('batches screen views in the backend shape', () async {
    final t = build()..setSignedIn(true);
    t.recordScreen('/home');
    t.recordScreen('/cart');
    await t.flush();

    expect(batches, hasLength(1));
    final events = batches.single;
    expect(events.map((e) => e['eventType']), ['screen_view', 'screen_view']);
    expect(events.first['metadata']['screen'], '/home');
    expect(events.first['metadata']['clientTime'], '2026-01-01T10:00:00.000Z');
    expect(events.first['platform'], 'android');
    // userId / ip / userAgent come from the server, never the client.
    expect(events.first.containsKey('userId'), isFalse);
    expect(t.pending, isEmpty);
  });

  test('skips a repeated screen but records a return to it later', () async {
    final t = build()..setSignedIn(true);
    t.recordScreen('/home');
    t.recordScreen('/home');
    t.recordScreen('/cart');
    t.recordScreen('/home');
    expect(t.pending.map((e) => e['metadata']['screen']), [
      '/home',
      '/cart',
      '/home',
    ]);
  });

  test('splits a backlog into batches of at most maxBatch', () async {
    final t = build(maxBatch: 2)..setSignedIn(true);
    for (var i = 0; i < 5; i++) {
      t.record('app_event', {'i': i});
    }
    await t.flush();
    expect(batches.map((b) => b.length), [2, 2, 1]);
    expect(t.pending, isEmpty);
  });

  test('caps requests per flush and per minute', () async {
    final t = build(maxBatch: 1)..setSignedIn(true);
    for (var i = 0; i < 30; i++) {
      t.record('app_event', {'i': i});
    }
    // 3 requests per flush.
    await t.flush();
    expect(batches, hasLength(3));
    // 20 per minute in total, however often flush runs.
    for (var i = 0; i < 10; i++) {
      await t.flush();
    }
    expect(batches, hasLength(20));
    now = now.add(const Duration(minutes: 1));
    await t.flush();
    expect(batches, hasLength(23));
  });

  test('keeps the batch on 429 and waits before retrying', () async {
    final t = build()..setSignedIn(true);
    t.recordScreen('/home');
    failWith = const RateLimitFailure('slow down');
    await t.flush();
    expect(t.pending, hasLength(1));

    failWith = null;
    now = now.add(const Duration(seconds: 30));
    await t.flush();
    expect(batches, isEmpty, reason: 'still backing off');

    now = now.add(const Duration(seconds: 31));
    await t.flush();
    expect(batches, hasLength(1));
    expect(t.pending, isEmpty);
  });

  test(
    'retries a network failure, then drops the batch after 3 tries',
    () async {
      final t = build()..setSignedIn(true);
      t.recordScreen('/home');
      failWith = const NetworkFailure();
      await t.flush();
      await t.flush();
      expect(t.pending, hasLength(1));
      await t.flush();
      expect(t.pending, isEmpty);
    },
  );

  test('drops a batch the server rejects as invalid', () async {
    final t = build()..setSignedIn(true);
    t.recordScreen('/home');
    failWith = const ValidationFailure('bad');
    await t.flush();
    expect(t.pending, isEmpty);
  });

  test('signing out drops the queue', () async {
    final t = build()..setSignedIn(true);
    t.recordScreen('/home');
    t.setSignedIn(false);
    expect(t.pending, isEmpty);
    t.setSignedIn(true);
    // The last-screen memory is reset too, so the new session records it.
    t.recordScreen('/home');
    expect(t.pending, hasLength(1));
  });

  test('bounds the queue, dropping the oldest events', () {
    final t = build(maxQueue: 3)..setSignedIn(true);
    for (var i = 0; i < 5; i++) {
      t.record('app_event', {'i': i});
    }
    expect(t.pending.map((e) => e['metadata']['i']), [2, 3, 4]);
  });

  test('never throws when the sender throws synchronously', () async {
    final t = ActivityTracker(
      send: (_) => throw StateError('boom'),
      clock: () => now,
    )..setSignedIn(true);
    t.recordScreen('/home');
    await expectLater(t.flush(), completes);
  });
}
