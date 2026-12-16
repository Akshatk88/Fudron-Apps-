import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/core/services/order_alert_service.dart';
import 'package:food_user_application/core/services/order_resolution_tracker.dart';
import 'package:food_user_application/core/utils/coalesced_task.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/incoming_order_queue.dart';

OrderModel order(String id, String status, {String? displayId}) =>
    OrderModel.fromJson({
      '_id': id,
      'order_id': displayId ?? 'FOD-$id',
      'orderStatus': status,
      'createdAt': '2026-08-19T07:00:00.000Z',
      'items': <dynamic>[],
      'pricing': <String, dynamic>{},
      'payment': <String, dynamic>{},
      'deliveryAddress': <String, dynamic>{},
    });

void main() {
  group('CoalescedTask (live orders refresh)', () {
    test(
      'a burst of calls runs the task at most twice, never in parallel',
      () async {
        var runs = 0;
        var running = 0;
        var maxParallel = 0;
        final gates = <Completer<void>>[];
        final task = CoalescedTask(() async {
          runs++;
          running++;
          if (running > maxParallel) maxParallel = running;
          final gate = Completer<void>();
          gates.add(gate);
          await gate.future;
          running--;
        });

        final first = task();
        final burst = [for (var i = 0; i < 20; i++) task()];
        await Future<void>.delayed(Duration.zero);
        expect(runs, 1);
        gates[0].complete();
        await Future<void>.delayed(Duration.zero);
        expect(runs, 2, reason: 'one follow-up for the whole burst');
        gates[1].complete();
        await Future.wait([first, ...burst]);
        expect(runs, 2);
        expect(maxParallel, 1);
        expect(task.isRunning, isFalse);
      },
    );

    test(
      'a caller during a run waits for a run that started after its call',
      () async {
        final applied = <int>[];
        var counter = 0;
        final gates = <Completer<void>>[];
        final task = CoalescedTask(() async {
          final n = ++counter;
          final gate = Completer<void>();
          gates.add(gate);
          await gate.future;
          applied.add(n);
        });

        unawaited(task());
        await Future<void>.delayed(Duration.zero);
        var lateCallerDone = false;
        unawaited(task().then((_) => lateCallerDone = true));
        gates[0].complete();
        await Future<void>.delayed(Duration.zero);
        expect(
          lateCallerDone,
          isFalse,
          reason: 'run 1 started before the call',
        );
        gates[1].complete();
        await Future<void>.delayed(Duration.zero);
        expect(lateCallerDone, isTrue);
        expect(applied, [1, 2], reason: 'results applied strictly in order');
      },
    );

    test(
      'a failing run reports the error and does not block later calls',
      () async {
        var fail = true;
        var runs = 0;
        final task = CoalescedTask(() async {
          runs++;
          if (fail) throw StateError('boom');
        });
        await expectLater(task(), throwsStateError);
        expect(task.isRunning, isFalse);
        fail = false;
        await task();
        expect(runs, 2);
      },
    );
  });

  group('dedupeById', () {
    test('keeps the first of each id, in order', () {
      final out = dedupeById(['a1', 'b1', 'a2', 'c1', 'b2'], (s) => s[0]);
      expect(out, ['a1', 'b1', 'c1']);
    });

    test('empty ids are never collapsed', () {
      final out = dedupeById(['x', '', '', 'x'], (s) => s);
      expect(out, ['x', '', '']);
    });
  });

  group('IncomingOrderQueue', () {
    test('the first order shows, the rest wait in arrival order', () {
      final q = IncomingOrderQueue();
      expect(q.offer('A'), isTrue);
      expect(q.offer('B', fssaiWarning: 'fssai'), isFalse);
      expect(q.offer('C'), isFalse);
      expect(q.showing, 'A');
      expect(q.waitingCount, 2);

      final next = q.next();
      expect(next?.orderId, 'B');
      expect(next?.fssaiWarning, 'fssai');
      expect(q.showing, 'B');
      expect(q.next()?.orderId, 'C');
      expect(q.next(), isNull);
      expect(q.showing, isNull);
    });

    test('the same order is never held twice (socket + push + native)', () {
      final q = IncomingOrderQueue();
      expect(q.offer('A'), isTrue);
      expect(q.offer('A'), isFalse);
      expect(q.offer('B'), isFalse);
      expect(q.offer('B'), isFalse);
      expect(q.waitingCount, 1);
      expect(q.offer(''), isFalse);
    });

    test('answered/cancelled orders are skipped or removed', () {
      final q = IncomingOrderQueue();
      q.offer('A');
      q.offer('B');
      q.offer('C');
      q.offer('D');
      q.remove('C');
      final next = q.next(skip: (id) => id == 'B');
      expect(next?.orderId, 'D');
      expect(q.next(), isNull);
    });

    test('clear forgets the open and waiting orders', () {
      final q = IncomingOrderQueue();
      q.offer('A');
      q.offer('B');
      q.clear();
      expect(q.showing, isNull);
      expect(q.waitingCount, 0);
      expect(q.offer('B'), isTrue);
    });
  });

  group('OrderAlertService.pendingRingOrder', () {
    setUp(OrderResolutionTracker.clear);
    tearDown(OrderResolutionTracker.clear);

    final now = DateTime(2026, 8, 19, 12);
    const window = Duration(seconds: 60);

    test('rings on for another new order still inside its ring window', () {
      final next = OrderAlertService.pendingRingOrder(
        [order('A', 'created'), order('B', 'created')],
        alertedAt: {
          'A': now.subtract(const Duration(seconds: 5)),
          'B': now.subtract(const Duration(seconds: 20)),
        },
        except: 'A',
        now: now,
        window: window,
      );
      expect(next?.orderId, 'B');
      expect(next?.remaining, const Duration(seconds: 40));
    });

    test('silent when the rest are answered, resolved or long expired', () {
      OrderResolutionTracker.markResolved('C');
      final next = OrderAlertService.pendingRingOrder(
        [
          order('A', 'created'),
          order('B', 'confirmed'),
          order('C', 'created'),
          order('D', 'created'),
          order('E', 'created'), // never alerted
        ],
        alertedAt: {
          'A': now,
          'B': now,
          'C': now,
          'D': now.subtract(const Duration(minutes: 5)),
        },
        except: 'A',
        now: now,
        window: window,
      );
      expect(next, isNull);
    });

    test('matches the alert by display id as well as the Mongo id', () {
      final next = OrderAlertService.pendingRingOrder(
        [order('B', 'created', displayId: 'FOD-9')],
        alertedAt: {'FOD-9': now},
        except: 'A',
        now: now,
        window: window,
      );
      expect(next?.orderId, 'B');
    });
  });
}
