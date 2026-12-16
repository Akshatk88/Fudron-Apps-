import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/core/utils/coalescing_runner.dart';
import 'package:food_user_application/features/orders/application/offer_queue.dart';
import 'package:food_user_application/features/orders/application/orders_state.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';

DeliveryOrder _offer(
  String id, {
  String? code,
  String restaurant = '',
  DateTime? deadline,
  String phase = 'en_route_to_pickup',
}) => DeliveryOrder.fromRealtimePayload({
  'orderMongoId': id,
  'orderId': code ?? 'FOD-$id',
  'restaurantName': restaurant,
  'currentPhase': phase,
  if (deadline != null) 'acceptanceDeadlineAt': deadline.toIso8601String(),
});

void main() {
  group('OfferQueue', () {
    var now = DateTime(2026, 12, 7, 12);
    OfferQueue queue() => OfferQueue(clock: () => now);

    setUp(() => now = DateTime(2026, 12, 7, 12));

    test('a burst is shown one at a time, oldest first', () {
      final q = queue();
      expect(q.add(_offer('a')), isTrue);
      expect(q.add(_offer('b')), isTrue);
      expect(q.add(_offer('c')), isTrue);
      expect(q.takeNext()?.id, 'a');
      expect(q.takeNext()?.id, 'b');
      expect(q.takeNext()?.id, 'c');
      expect(q.takeNext(), isNull);
    });

    test('socket + FCM copies of one offer are queued once', () {
      final q = queue();
      expect(q.add(_offer('a')), isTrue);
      // Same order named by its code only, and again by Mongo id.
      expect(q.add(_offer('a', restaurant: 'Spice Hub')), isFalse);
      expect(q.add(_offer('x', code: 'FOD-a')), isFalse);
      expect(q.length, 1);
      // The richer copy replaced the bare push.
      expect(q.takeNext()?.restaurant.name, 'Spice Hub');
    });

    test('a richer waiting copy is not replaced by a bare one', () {
      final q = queue()
        ..add(_offer('a', restaurant: 'Spice Hub'))
        ..add(_offer('a'));
      expect(q.takeNext()?.restaurant.name, 'Spice Hub');
    });

    test('withdrawn offers (by id or by code) leave the queue', () {
      final q = queue()
        ..add(_offer('a'))
        ..add(_offer('b'))
        ..add(_offer('c'));
      q.removeWhereIds(['FOD-b']);
      q.removeWhereIds(['c', null, '']);
      expect(q.contains(['b']), isFalse);
      expect(q.takeNext()?.id, 'a');
      expect(q.takeNext(), isNull);
    });

    test('expired offers are skipped', () {
      final q = queue()
        ..add(_offer('old')) // no deadline: maxAge after queueing
        ..add(_offer('soon', deadline: now.add(const Duration(seconds: 50))))
        ..add(_offer('late', deadline: now.add(const Duration(minutes: 5))));
      now = now.add(const Duration(seconds: 48));
      // 'old' is 48s old (> 45s), 'soon' has 2s left (< 3s minimum).
      expect(q.takeNext()?.id, 'late');
    });

    test('discard drops answered offers on the way', () {
      final q = queue()
        ..add(_offer('a'))
        ..add(_offer('b'));
      expect(q.takeNext(discard: (o) => o.id == 'a')?.id, 'b');
      expect(q.isEmpty, isTrue);
    });

    test('the queue is capped, dropping the oldest', () {
      final q = OfferQueue(maxLength: 2, clock: () => now)
        ..add(_offer('a'))
        ..add(_offer('b'))
        ..add(_offer('c'));
      expect(q.length, 2);
      expect(q.takeNext()?.id, 'b');
    });

    test('matches by Mongo id or order code, ignoring blanks', () {
      final o = _offer('a');
      expect(OfferQueue.matches(o, ['a']), isTrue);
      expect(OfferQueue.matches(o, ['FOD-a']), isTrue);
      expect(OfferQueue.matches(o, [null, '', 'z']), isFalse);
    });
  });

  group('CoalescingRunner', () {
    test('concurrent requests share one run plus one follow-up', () async {
      var runs = 0;
      final gate = <Completer<void>>[];
      final runner = CoalescingRunner(() {
        runs++;
        final c = Completer<void>();
        gate.add(c);
        return c.future;
      });

      final first = runner.run();
      final second = runner.run();
      final third = runner.run();
      expect(runs, 1);
      gate.removeAt(0).complete();
      await Future<void>.delayed(Duration.zero);
      // A request arrived mid-flight: exactly one more run, not two.
      expect(runs, 2);
      gate.removeAt(0).complete();
      await Future.wait([first, second, third]);
      expect(runs, 2);
      expect(runner.isRunning, isFalse);
    });

    test('a lone request runs once', () async {
      var runs = 0;
      final runner = CoalescingRunner(() async => runs++);
      await runner.run();
      await runner.run();
      expect(runs, 2);
    });

    test('schedule gathers a burst into one run', () async {
      var runs = 0;
      final runner = CoalescingRunner(
        () async => runs++,
        delay: const Duration(milliseconds: 20),
      );
      for (var i = 0; i < 25; i++) {
        runner.schedule();
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(runs, 1);
      runner.dispose();
      runner.schedule();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(runs, 1);
    });
  });

  group('ActiveOrdersView', () {
    test('a changed offers list alone is not a change', () {
      final active = [_offer('a', phase: 'at_pickup')];
      final before = OrdersLoaded(
        availableOrders: [_offer('x')],
        activeOrders: active,
      );
      final after = OrdersLoaded(
        availableOrders: [_offer('x'), _offer('y')],
        activeOrders: active,
      );
      expect(before == after, isFalse);
      expect(ActiveOrdersView(before) == ActiveOrdersView(after), isTrue);
    });

    test('a delivery moving on is a change', () {
      final before = OrdersLoaded(
        availableOrders: const [],
        activeOrders: [_offer('a', phase: 'at_pickup')],
      );
      final after = OrdersLoaded(
        availableOrders: const [],
        activeOrders: [_offer('a', phase: 'en_route_to_delivery')],
      );
      expect(ActiveOrdersView(before) == ActiveOrdersView(after), isFalse);
      expect(
        ActiveOrdersView(const OrdersLoading()) ==
            ActiveOrdersView(const OrdersLoading()),
        isTrue,
      );
      expect(
        ActiveOrdersView(const OrdersLoading()) == ActiveOrdersView(before),
        isFalse,
      );
    });
  });
}
