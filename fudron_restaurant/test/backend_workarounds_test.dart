import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/core/utils/order_reference_text.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/notifications/domain/notification_model.dart';

/// A minimal `GET /food/restaurant/current` restaurant (toRestaurantProfile).
Map<String, dynamic> _profile({Object? pendingProfileChanges}) => {
  '_id': '6650ab12cd34ef56ab78cd90',
  'restaurantName': 'Test Kitchen',
  'status': 'approved',
  'wasEverApproved': true,
  'location': {
    'latitude': 22.7,
    'longitude': 75.8,
    'addressLine1': 'Old Street 1',
    'city': 'Indore',
  },
  // The profile's projection drops rating/totalRatings, so they come back 0.
  'rating': 0,
  'totalRatings': 0,
  'pendingProfileChanges': ?pendingProfileChanges,
};

void main() {
  group('RestaurantRating (public GET /food/restaurant/restaurants/:id)', () {
    test('reads rating and totalRatings', () {
      final r = RestaurantRating.tryParse({'rating': 4.5, 'totalRatings': 2});
      expect(r!.rating, 4.5);
      expect(r.totalRatings, 2);
      expect(r.hasRatings, isTrue);
    });

    test('accepts numeric strings and clamps out-of-range values', () {
      final r = RestaurantRating.tryParse({'rating': '7', 'totalRatings': '3'});
      expect(r!.rating, 5);
      expect(r.totalRatings, 3);
    });

    test('null when the restaurant has neither field or is not a map', () {
      expect(RestaurantRating.tryParse({'name': 'x'}), isNull);
      expect(RestaurantRating.tryParse(null), isNull);
    });

    test('0 ratings is not "has ratings"', () {
      final r = RestaurantRating.tryParse({'rating': 0, 'totalRatings': 0});
      expect(r!.hasRatings, isFalse);
    });
  });

  group('Pending location change (pendingProfileChanges)', () {
    test('no pending change → no pending location state', () {
      final m = RestaurantModel.fromJson(_profile());
      expect(m.hasPendingLocationUpdate, isFalse);
      expect(m.locationUpdateStatus, '');
      expect(m.pendingLatitude, isNull);
      expect(m.pendingAddress, '');
    });

    test('staged location shows as pending with the proposed pin/address', () {
      final m = RestaurantModel.fromJson(
        _profile(
          pendingProfileChanges: {
            'hasPendingUpdate': true,
            'proposed': {
              'addressLine1': 'New Road 5',
              'area': 'Palasia',
              'city': 'Indore',
              'state': 'MP',
              'pincode': '452001',
              'location': {
                'type': 'Point',
                'coordinates': [75.9, 22.8],
                'latitude': 22.8,
                'longitude': 75.9,
                'formattedAddress': 'New Road 5, Palasia, Indore',
              },
            },
            'previous': {'addressLine1': 'Old Street 1'},
            'changeTypes': ['location'],
            'reason': 'location',
          },
        ),
      );
      expect(m.hasPendingLocationUpdate, isTrue);
      expect(m.pendingLatitude, 22.8);
      expect(m.pendingLongitude, 75.9);
      expect(m.pendingAddress, 'New Road 5, Palasia, Indore, MP, 452001');
      // No rejection reason is stored server-side for a staged change.
      expect(m.locationRejectionReason, '');
    });

    test('a zone-only change is still a pending location change', () {
      final m = RestaurantModel.fromJson(
        _profile(
          pendingProfileChanges: {
            'hasPendingUpdate': true,
            'proposed': {'zoneId': '6650ab12cd34ef56ab78cd91'},
          },
        ),
      );
      expect(m.hasPendingLocationUpdate, isTrue);
      expect(m.pendingLatitude, isNull);
      expect(m.pendingAddress, '');
    });

    test('a non-location change (e.g. bank) is not a location change', () {
      final m = RestaurantModel.fromJson(
        _profile(
          pendingProfileChanges: {
            'hasPendingUpdate': true,
            'proposed': {'ifscCode': 'HDFC0000001'},
            'changeTypes': ['bank'],
          },
        ),
      );
      expect(m.hasPendingLocationUpdate, isFalse);
    });

    test('hasPendingUpdate false is ignored', () {
      final change = PendingLocationChange.fromPendingProfileChanges({
        'hasPendingUpdate': false,
        'proposed': {'city': 'Bhopal'},
        'changeTypes': ['location'],
      });
      expect(change, isNull);
    });

    test('withFssai keeps the pending address', () {
      final m = RestaurantModel.fromJson(
        _profile(
          pendingProfileChanges: {
            'hasPendingUpdate': true,
            'proposed': {'city': 'Bhopal'},
          },
        ),
      ).withFssai(null);
      expect(m.pendingAddress, 'Bhopal');
      expect(m.hasPendingLocationUpdate, isTrue);
    });
  });

  group('Order ids in notification texts (order.helpers.js)', () {
    const mongoId = '6650ab12cd34ef56ab78cd90';

    setUp(OrderCodeCache.clear);

    test('known order → its code', () {
      expect(
        humanizeOrderReferences(
          'Order #$mongoId is waiting for review.',
          codeFor: (id) => id == mongoId ? 'FOD-123456' : null,
        ),
        'Order #FOD-123456 is waiting for review.',
      );
    });

    test('unknown order → "your order", never the raw id', () {
      expect(
        humanizeOrderReferences('Order #$mongoId is waiting for review.'),
        'Your order is waiting for review.',
      );
      expect(
        humanizeOrderReferences('Payment received for order $mongoId.'),
        'Payment received for your order.',
      );
    });

    test('ids are matched case-insensitively', () {
      expect(
        humanizeOrderReferences(
          'Order #${mongoId.toUpperCase()} updated',
          codeFor: (id) => id == mongoId ? 'FOD-1' : null,
        ),
        'Order #FOD-1 updated',
      );
    });

    test(
      'a bare id that is not called an order is left alone unless known',
      () {
        expect(humanizeOrderReferences('Ref $mongoId'), 'Ref $mongoId');
        expect(
          humanizeOrderReferences('Ref $mongoId', codeFor: (_) => 'FOD-9'),
          'Ref #FOD-9',
        );
      },
    );

    test('texts without ids are unchanged', () {
      const text = 'Order #FOD-123456 is ready. Call 9876543210.';
      expect(humanizeOrderReferences(text), text);
      expect(mongoIdsIn(text), isEmpty);
    });

    test('OrderCodeCache remembers codes by lower-case id', () {
      OrderCodeCache.remember(mongoId.toUpperCase(), 'FOD-77');
      expect(OrderCodeCache.lookup(mongoId), 'FOD-77');
      expect(OrderCodeCache.lookup('ffffffffffffffffffffffff'), isNull);
    });

    test('NotificationModel keeps its id-derived time and rewrites text', () {
      final n = NotificationModel.fromJson({
        '_id': mongoId,
        'title': 'New order received',
        'message': 'Order #$mongoId is waiting for review.',
        'source': 'ORDER',
      });
      expect(n.mentionedIds, {mongoId});
      final readable = n.withReadableOrderRefs((_) => null);
      expect(readable.message, 'Your order is waiting for review.');
      expect(readable.title, 'New order received');
      expect(readable.createdAt, n.createdAt);
      expect(readable.id, n.id);
    });
  });
}
