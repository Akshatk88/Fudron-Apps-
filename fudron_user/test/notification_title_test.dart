import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/core/utils/notification_title.dart';
import 'package:food_user_application/src/data/models/wallet_model.dart';
import 'package:food_user_application/src/platform/notifications/push_service.dart';

void main() {
  group('stripAppTitlePrefix', () {
    test('removes the backend app tags with their emoji', () {
      expect(
        stripAppTitlePrefix('👤 [User] Order confirmed'),
        'Order confirmed',
      );
      expect(stripAppTitlePrefix('🏪 [Shop] New order'), 'New order');
      expect(stripAppTitlePrefix('🛵 [Rider] Pickup ready'), 'Pickup ready');
      expect(stripAppTitlePrefix('🛡️ [Admin] Alert'), 'Alert');
    });

    test('removes a bare tag, any case', () {
      expect(stripAppTitlePrefix('[User] Order confirmed'), 'Order confirmed');
      expect(stripAppTitlePrefix('  [user]Delivered'), 'Delivered');
    });

    test('keeps titles without an app tag', () {
      expect(stripAppTitlePrefix('Order confirmed'), 'Order confirmed');
      expect(stripAppTitlePrefix('[Offer] 50% off'), '[Offer] 50% off');
      expect(stripAppTitlePrefix('🎉 Big sale'), '🎉 Big sale');
      expect(stripAppTitlePrefix('Your [User] profile'), 'Your [User] profile');
    });

    test('only strips one leading tag', () {
      expect(stripAppTitlePrefix('👤 [User] [Shop] x'), '[Shop] x');
    });

    test('null or tag-only titles come back empty', () {
      expect(stripAppTitlePrefix(null), '');
      expect(stripAppTitlePrefix('👤 [User]'), '');
    });
  });

  group('pushTitleOf', () {
    test('strips the tag from the notification block', () {
      const message = RemoteMessage(
        notification: RemoteNotification(title: '👤 [User] Order delivered'),
      );
      expect(pushTitleOf(message), 'Order delivered');
    });

    test('strips the tag from a data-only message', () {
      const message = RemoteMessage(
        data: {'title': '👤 [User] Payment received'},
      );
      expect(pushTitleOf(message), 'Payment received');
    });

    test('falls back when there is no usable title', () {
      expect(pushTitleOf(const RemoteMessage()), 'Order Update');
      const tagOnly = RemoteMessage(data: {'title': '👤 [User]'});
      expect(pushTitleOf(tagOnly), 'Order Update');
    });
  });

  test('inbox rows drop the tag', () {
    final n = AppNotification.fromApi({
      '_id': '1',
      'title': '👤 [User] Order confirmed',
      'message': 'Your order is confirmed',
    });
    expect(n.title, 'Order confirmed');
    expect(n.message, 'Your order is confirmed');
  });
}
