import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/history/presentation/screens/history_screen.dart';
import 'package:food_user_application/features/orders/application/rejected_offers_store.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';
import 'package:food_user_application/features/orders/data/orders_repository.dart';
import 'package:food_user_application/features/profile/application/availability_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _mongoId = '665f00000000000000000001';
const _code = 'FOD-123456';

void main() {
  group('RejectedOffersStore helpers', () {
    final now = DateTime(2026, 12, 7, 12);
    int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;

    test('decode reads ids with numeric or string times and drops junk', () {
      expect(RejectedOffersStore.decode(null), isEmpty);
      expect(RejectedOffersStore.decode(''), isEmpty);
      expect(RejectedOffersStore.decode('not json'), isEmpty);
      expect(RejectedOffersStore.decode('[1,2]'), isEmpty);
      expect(
        RejectedOffersStore.decode('{"a":1700000000000,"b":"5","c":"x","":3}'),
        {'a': 1700000000000, 'b': 5},
      );
    });

    test('encode and decode round-trip', () {
      final entries = {_mongoId: 1, _code: 2};
      expect(
        RejectedOffersStore.decode(RejectedOffersStore.encode(entries)),
        entries,
      );
    });

    test('prune drops entries 12h or older and future-dated ones', () {
      final entries = {
        'fresh': ago(const Duration(hours: 1)),
        'almost': ago(const Duration(hours: 11, minutes: 59)),
        'old': ago(const Duration(hours: 12)),
        'older': ago(const Duration(days: 2)),
        'future': now.add(const Duration(minutes: 5)).millisecondsSinceEpoch,
      };
      RejectedOffersStore.prune(entries, now);
      expect(entries.keys, unorderedEquals(['fresh', 'almost']));
    });

    test('isRejected only within the 12h window', () {
      final entries = {
        'fresh': ago(const Duration(minutes: 1)),
        'old': ago(const Duration(hours: 13)),
      };
      expect(RejectedOffersStore.isRejected(entries, 'fresh', now), isTrue);
      expect(RejectedOffersStore.isRejected(entries, ' fresh ', now), isTrue);
      expect(RejectedOffersStore.isRejected(entries, 'old', now), isFalse);
      expect(RejectedOffersStore.isRejected(entries, 'other', now), isFalse);
      expect(RejectedOffersStore.isRejected(entries, null, now), isFalse);
      expect(RejectedOffersStore.isRejected(entries, '', now), isFalse);
    });
  });

  group(
    'RejectedOffersStore.isRejectedOffer (GET /orders/available entry)',
    () {
      bool rejected(String? id) => id == _mongoId || id == _code;
      Map<String, dynamic> offer(Map<String, dynamic> extra) => {
        '_id': 'other-id',
        'orderMongoId': 'other-id',
        'orderId': 'FOD-000000',
        'deliveryPartnerId': null,
        ...extra,
      };

      test(
        'unassigned offer is hidden when its _id or order code was rejected',
        () {
          expect(
            RejectedOffersStore.isRejectedOffer(
              offer({'_id': _mongoId, 'orderMongoId': _mongoId}),
              rejected: rejected,
            ),
            isTrue,
          );
          expect(
            RejectedOffersStore.isRejectedOffer(
              offer({'orderId': _code}),
              rejected: rejected,
            ),
            isTrue,
          );
        },
      );

      test('other offers stay', () {
        expect(
          RejectedOffersStore.isRejectedOffer(offer({}), rejected: rejected),
          isFalse,
        );
      });

      test('an order since assigned to the rider is never hidden', () {
        expect(
          RejectedOffersStore.isRejectedOffer(
            offer({'_id': _mongoId, 'deliveryPartnerId': 'rider-1'}),
            rejected: rejected,
          ),
          isFalse,
        );
        expect(
          RejectedOffersStore.isRejectedOffer(
            offer({
              '_id': _mongoId,
              'assignedDispatchLeg': {'legId': 'restaurant:1'},
            }),
            rejected: rejected,
          ),
          isFalse,
        );
      });

      test('split-dispatch legs are left to the backend', () {
        expect(
          RejectedOffersStore.isRejectedOffer(
            offer({'_id': _mongoId, 'dispatchOfferType': 'split_leg'}),
            rejected: rejected,
          ),
          isFalse,
        );
      });
    },
  );

  group('RejectedOffersStore persistence', () {
    setUp(RejectedOffersStore.resetForTest);

    test('add persists, contains matches, remove forgets', () async {
      SharedPreferences.setMockInitialValues({});
      await RejectedOffersStore.add([_mongoId, _code, '', null]);
      expect(RejectedOffersStore.contains(_mongoId), isTrue);
      expect(RejectedOffersStore.contains(_code), isTrue);
      expect(RejectedOffersStore.contains('else'), isFalse);

      final prefs = await SharedPreferences.getInstance();
      final saved = RejectedOffersStore.decode(
        prefs.getString(RejectedOffersStore.prefKey),
      );
      expect(saved.keys, unorderedEquals([_mongoId, _code]));

      await RejectedOffersStore.remove([_mongoId, _code]);
      expect(RejectedOffersStore.contains(_mongoId), isFalse);
      expect(prefs.getString(RejectedOffersStore.prefKey), isNull);
    });

    test('loads saved entries and drops expired ones', () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        RejectedOffersStore.prefKey: RejectedOffersStore.encode({
          'recent': now
              .subtract(const Duration(hours: 2))
              .millisecondsSinceEpoch,
          'stale': now
              .subtract(const Duration(hours: 13))
              .millisecondsSinceEpoch,
        }),
      });
      await RejectedOffersStore.ensureLoaded();
      expect(RejectedOffersStore.contains('recent'), isTrue);
      expect(RejectedOffersStore.contains('stale'), isFalse);
    });
  });

  group('OrdersRepository.findOrderInList (offer details fallback)', () {
    final list = <Map<String, dynamic>>[
      {'_id': 'a1', 'orderMongoId': 'a1', 'orderId': 'FOD-AAAAAA'},
      {'_id': _mongoId, 'orderMongoId': _mongoId, 'orderId': _code},
    ];

    test('matches by Mongo id', () {
      expect(
        OrdersRepository.findOrderInList(list, _mongoId)?['orderId'],
        _code,
      );
    });

    test('matches by order code, with or without #', () {
      expect(OrdersRepository.findOrderInList(list, _code)?['_id'], _mongoId);
      expect(
        OrdersRepository.findOrderInList(list, '#$_code')?['_id'],
        _mongoId,
      );
    });

    test('no match or empty id gives null', () {
      expect(OrdersRepository.findOrderInList(list, 'missing'), isNull);
      expect(OrdersRepository.findOrderInList(list, ' '), isNull);
      expect(OrdersRepository.findOrderInList(const [], _mongoId), isNull);
    });

    test('the matched entry parses into the offered order', () {
      final match = OrdersRepository.findOrderInList([
        {
          '_id': _mongoId,
          'orderMongoId': _mongoId,
          'orderId': _code,
          'restaurantName': 'Spice Hub',
          'riderEarning': 42,
          'deliveryPartnerId': null,
        },
      ], _code)!;
      final order = DeliveryOrder.fromJson(match);
      expect(order.id, _mongoId);
      expect(order.orderCode, _code);
      expect(order.restaurant.name, 'Spice Hub');
      expect(order.riderEarning, 42);
    });
  });

  group('isCompletedTrip (trip history total)', () {
    test('only delivered trips count', () {
      expect(isCompletedTrip({'status': 'Completed'}), isTrue);
      expect(isCompletedTrip({'status': 'delivered'}), isTrue);
      expect(isCompletedTrip({'status': 'Pending'}), isFalse);
      expect(isCompletedTrip({'status': 'Cancelled'}), isFalse);
      expect(isCompletedTrip(<String, dynamic>{}), isFalse);
    });
  });

  group('locationUpdateIds (update-location socket emit)', () {
    DeliveryOrder order(Map<String, dynamic> json) =>
        DeliveryOrder.fromJson(json);

    test('Mongo id first, then the order code', () {
      expect(locationUpdateIds(order({'_id': _mongoId, 'orderId': _code})), [
        _mongoId,
        _code,
      ]);
    });

    test('one update when there is no separate code', () {
      expect(locationUpdateIds(order({'_id': _mongoId})), [_mongoId]);
      expect(locationUpdateIds(order({'_id': _mongoId, 'orderId': _mongoId})), [
        _mongoId,
      ]);
    });
  });
}
