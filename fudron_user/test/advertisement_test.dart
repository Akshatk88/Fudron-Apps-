import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/core/config/api_config.dart';
import 'package:food_user_application/src/data/models/advertisement_model.dart';
import 'package:food_user_application/src/presentation/home/viewmodels/ad_tracker.dart';

void main() {
  group('AdvertisementModel', () {
    test('parses the public ad view and resolves a relative upload path', () {
      final ads = AdvertisementModel.listFromApi({
        'advertisements': [
          {
            '_id': 'ad1',
            'title': 'Weekend feast',
            'description': '',
            'adsType': 'Banner Promotion',
            'imageUrl': '/uploads/ads/a.webp',
            'priority': '1',
            'restaurantId': 'r1',
            'restaurantName': 'Spice Hub',
          },
        ],
      });
      expect(ads, hasLength(1));
      final ad = ads.single;
      expect(ad.id, 'ad1');
      expect(ad.restaurantId, 'r1');
      expect(ad.title, 'Weekend feast');
      expect(ad.adsType, 'Banner Promotion');
      expect(ad.priority, '1');
      expect(ad.restaurantName, 'Spice Hub');
      expect(ad.imageUrl, '${ApiConfig.host}/uploads/ads/a.webp');
    });

    test('keeps absolute image URLs and server order', () {
      final ads = AdvertisementModel.listFromApi({
        'advertisements': [
          {'_id': 'b', 'restaurantId': 'r2', 'imageUrl': 'https://x.y/b.png'},
          {'_id': 'a', 'restaurantId': 'r1'},
        ],
      });
      expect(ads.map((a) => a.id), ['b', 'a']);
      expect(ads.first.imageUrl, 'https://x.y/b.png');
      expect(ads.last.imageUrl, '');
      expect(ads.last.priority, '2');
    });

    test('drops ads that cannot be opened or tracked', () {
      final ads = AdvertisementModel.listFromApi({
        'advertisements': [
          {'_id': '', 'restaurantId': 'r1'},
          {'_id': 'a2'},
          {
            '_id': 'a3',
            'restaurantId': {'_id': 'r3'},
          },
          'junk',
        ],
      });
      expect(ads.map((a) => a.id), ['a3']);
      expect(ads.single.restaurantId, 'r3');
    });

    test('tolerates a missing or malformed payload', () {
      expect(AdvertisementModel.listFromApi(null), isEmpty);
      expect(AdvertisementModel.listFromApi({'advertisements': 'x'}), isEmpty);
    });
  });

  group('AdTracker', () {
    test(
      'counts an impression once per ad per session, clicks every time',
      () async {
        final sent = <String>[];
        final tracker = AdTracker((id, event) async => sent.add('$id:$event'));

        expect(tracker.impression('a'), isTrue);
        expect(tracker.impression('a'), isFalse);
        expect(tracker.impression('b'), isTrue);
        tracker.click('a');
        tracker.click('a');
        await Future<void>.delayed(Duration.zero);

        expect(sent, ['a:impression', 'b:impression', 'a:click', 'a:click']);
        expect(tracker.hasImpression('a'), isTrue);
      },
    );

    test('swallows send failures', () async {
      final tracker = AdTracker((id, event) async => throw Exception('down'));
      expect(tracker.impression('a'), isTrue);
      tracker.click('a');
      await Future<void>.delayed(Duration.zero);
      // Still deduped after a failed send — no retry storm.
      expect(tracker.impression('a'), isFalse);
    });
  });

  group('visibleFraction', () {
    test('fully inside, half, and outside the viewport', () {
      expect(
        visibleFraction(top: 100, height: 100, viewTop: 0, viewBottom: 800),
        1.0,
      );
      expect(
        visibleFraction(top: 750, height: 100, viewTop: 0, viewBottom: 800),
        0.5,
      );
      expect(
        visibleFraction(top: -60, height: 100, viewTop: 0, viewBottom: 800),
        closeTo(0.4, 1e-9),
      );
      expect(
        visibleFraction(top: 900, height: 100, viewTop: 0, viewBottom: 800),
        0.0,
      );
      expect(
        visibleFraction(top: 0, height: 0, viewTop: 0, viewBottom: 800),
        0.0,
      );
    });
  });
}
