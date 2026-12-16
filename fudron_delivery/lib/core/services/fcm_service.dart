import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';
import '../network/api_endpoints.dart';
import '../network/dio_client.dart';
import '../storage/token_storage.dart';
import 'new_order_overlay_bridge.dart';
import '../../features/settings/application/business_settings_controller.dart';
import '../../features/orders/application/rider_capacity_cache.dart';
import '../../features/orders/application/delivery_timing_store.dart';
import '../../features/orders/application/rejected_offers_store.dart';

const _incomingOrdersChannel = AndroidNotificationChannel(
  'incoming_orders_channel_v4',
  'Incoming Orders',
  description:
      'Full-screen incoming order alerts that require immediate action',
  importance: Importance.max,
  sound: RawResourceAndroidNotificationSound('tujh_bin'),
  playSound: true,
  enableVibration: true,
);

const _incomingOrdersChannelV3 = AndroidNotificationChannel(
  'incoming_orders_channel_v3',
  'Incoming Orders v3',
  description: 'Full-screen incoming order alerts fallback',
  importance: Importance.max,
  sound: RawResourceAndroidNotificationSound('tujh_bin'),
  playSound: true,
  enableVibration: true,
);

/// Stable notification id for an order's incoming alert.
int incomingOrderNotificationId(String orderId) =>
    orderId.hashCode & 0x7fffffff;

/// A dispatch offer push.
bool _isOrderOffer(Object? type) =>
    type == 'new_order' || type == 'new_order_available';

String? _orderIdOf(Map<String, dynamic> data) {
  final id = (data['orderMongoId'] ?? data['orderId'] ?? data['_id'])
      ?.toString();
  return (id == null || id.isEmpty) ? null : id;
}

/// " (incl. ₹X tip)" when the new-order push carries a customer tip
/// (`data.riderTip`, already part of the earnings figure), else "".
String _tipSuffix(Map<String, dynamic> data) {
  final tip = double.tryParse('${data['riderTip'] ?? ''}') ?? 0;
  return tip > 0 ? ' (incl. ₹${tip.toStringAsFixed(0)} tip)' : '';
}

/// Takes down the incoming-order alert for [orderId] wherever it is showing.
Future<void> dismissIncomingOrderAlert(String orderId) async {
  await NewOrderOverlayBridge.dismissOverlay();
  final localNotifications = FlutterLocalNotificationsPlugin();
  await localNotifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_fudron'),
    ),
    onDidReceiveBackgroundNotificationResponse:
        backgroundNotificationResponseHandler,
  );
  await localNotifications.cancel(incomingOrderNotificationId(orderId));
  await cancelFcmTrayCopy(orderId);
}

@pragma('vm:entry-point')
void backgroundNotificationResponseHandler(
  NotificationResponse response,
) async {
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {}
  final payload = response.payload;
  final actionId = response.actionId;

  // Only Accept is answered without UI.
  if (actionId == 'accept') {
    final orderId = _orderIdOfPayload(payload);
    if (orderId != null) {
      await _respondToOrderFromBackground(orderId: orderId, accept: true);
    }
  }
}

String? _orderIdOfPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map) {
      final id =
          (decoded['orderMongoId'] ?? decoded['orderId'] ?? decoded['_id'])
              ?.toString();
      return (id == null || id.isEmpty) ? null : id;
    }
  } catch (_) {}
  return payload;
}

Future<void> _respondToOrderFromBackground({
  required String orderId,
  required bool accept,
}) async {
  try {
    try {
      DartPluginRegistrant.ensureInitialized();
    } catch (_) {}
    const storage = FlutterSecureStorage();
    final token = await storage.read(key: 'access_token');
    if (token != null && token.isNotEmpty) {
      final dio = Dio(
        BaseOptions(
          baseUrl: AppConstants.baseUrl,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      await dio.patch(
        accept
            ? ApiEndpoints.orderAccept(orderId)
            : ApiEndpoints.orderReject(orderId),
      );
    }
  } catch (e) {
    print('[FCM Background Action] Error responding to order $orderId: $e');
  } finally {
    try {
      final localNotifications = FlutterLocalNotificationsPlugin();
      await localNotifications.cancel(incomingOrderNotificationId(orderId));
      await NewOrderOverlayBridge.dismissOverlay();
    } catch (_) {}
  }
}

/// Removes the OS-rendered copy of the new-order push.
Future<void> cancelFcmTrayCopy(String orderId) async {
  try {
    await FlutterLocalNotificationsPlugin().cancel(0, tag: 'order_$orderId');
  } catch (_) {
    // Worst case the tray copy stays — a duplicate, not a lost order.
  }
}

/// Must stay top-level / static so the Dart VM can invoke it in the background
/// isolate when a push arrives while the app is killed.
@pragma('vm:entry-point')
/// Adds "Delivered in 15 mins" under the server's "Order delivered" push (type
/// `order_completed`) when the acceptance time is known.
Future<String> _withDeliveryTime(Map<String, dynamic> data, String body) async {
  if (data['type']?.toString() != 'order_completed') return body;
  final mins = await DeliveryTimingStore.minutesFor({
    data['orderMongoId']?.toString(),
    data['orderId']?.toString(),
  });
  if (mins == null) return body;
  return '$body\n${DeliveryTimingStore.label(mins)}';
}

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  // Another rider accepted first — pull the alert down instead of leaving it
  // ringing until its own countdown expires.
  if (message.data['type'] == 'order_taken') {
    final orderId = _orderIdOf(message.data);
    if (orderId != null) await dismissIncomingOrderAlert(orderId);
    return;
  }

  if (Platform.isAndroid && _isOrderOffer(message.data['type'])) {
    print(
      '[FCM Background] new_order received on Android — handled by native Kotlin overlay/notifier',
    );
    return;
  }

  // At the order limit: nothing to ring for (the server refuses the accept).
  if (_isOrderOffer(message.data['type']) &&
      !(await RiderCapacityCache.canAcceptMore())) {
    return;
  }

  if (!_isOrderOffer(message.data['type'])) {
    // A message with a notification block is put in the tray by Android itself
    // while the app is in the background or closed.
    if (message.notification != null) return;
    try {
      final localNotifications = FlutterLocalNotificationsPlugin();
      await localNotifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_fudron'),
        ),
      );
      await localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_highImportanceChannel);

      final title =
          (message.notification?.title ??
                  message.data['title'] ??
                  'Fudron Partner Update')
              .toString();
      final body = await _withDeliveryTime(
        message.data,
        (message.notification?.body ??
                message.data['body'] ??
                'You have an order update')
            .toString(),
      );
      final notificationId =
          ((message.messageId?.hashCode ?? message.hashCode)) & 0x7fffffff;

      await localNotifications.show(
        notificationId,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _highImportanceChannel.id,
            _highImportanceChannel.name,
            channelDescription: _highImportanceChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@drawable/ic_stat_fudron',
            color: const Color(0xFFCD1818),
            playSound: true,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (_) {}
    return;
  }

  try {
    final localNotifications = FlutterLocalNotificationsPlugin();
    await localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_fudron'),
      ),
      onDidReceiveBackgroundNotificationResponse:
          backgroundNotificationResponseHandler,
    );
    await localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_incomingOrdersChannel);
    await localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_incomingOrdersChannelV3);

    final pickup =
        message.data['pickupAddress'] as String? ??
        message.data['restaurantName'] as String? ??
        'Restaurant';
    final drop =
        message.data['dropAddress'] as String? ??
        message.data['customerAddress'] as String? ??
        'Customer';
    final price =
        message.data['price'] as String? ??
        message.data['earnings'] as String? ??
        '';
    final distance =
        message.data['distance'] as String? ??
        message.data['tripDistanceKm'] as String? ??
        '';
    final showEarning = (await BusinessSettingsCache.read()).showEarning;
    final body = showEarning
        ? 'From: $pickup\nTo: $drop\nEarnings: ₹$price${_tipSuffix(message.data)} | Dist: ${distance}km'
        : 'From: $pickup\nTo: $drop\nDist: ${distance}km';

    await localNotifications.show(
      incomingOrderNotificationId(_orderIdOf(message.data) ?? ''),
      message.data['restaurantName'] as String? ?? 'New order available!',
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _incomingOrdersChannel.id,
          _incomingOrdersChannel.name,
          channelDescription: _incomingOrdersChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.call,
          fullScreenIntent: true,
          ongoing: true,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('tujh_bin'),
          enableVibration: true,
          styleInformation: BigTextStyleInformation(body),
          actions: const <AndroidNotificationAction>[
            AndroidNotificationAction(
              'accept',
              'Accept',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            AndroidNotificationAction(
              'reject',
              'Reject',
              showsUserInterface: true,
              cancelNotification: true,
            ),
          ],
        ),
      ),
      payload: jsonEncode(message.data),
    );
  } catch (_) {
    try {
      await FlutterLocalNotificationsPlugin().show(
        ((message.messageId?.hashCode ?? message.hashCode)) & 0x7fffffff,
        message.data['restaurantName'] as String? ?? 'New order',
        'Tap to view your new order',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _incomingOrdersChannel.id,
            _incomingOrdersChannel.name,
            channelDescription: _incomingOrdersChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            sound: const RawResourceAndroidNotificationSound('tujh_bin'),
            playSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (_) {
      // Genuinely nothing more we can do from a background isolate.
    }
  }
}

/// The backend's FCM_DEFAULT_CHANNEL_ID, used for every push that is NOT a
/// new-order alert (order status updates and the like).
const _highImportanceChannel = AndroidNotificationChannel(
  'high_importance_channel',
  'Order updates',
  description: 'Order status updates and alerts',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
);

class FcmService {
  FcmService(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  final _localNotifications = FlutterLocalNotificationsPlugin();
  final _notificationTapController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _notificationReceivedController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get onNotificationTap =>
      _notificationTapController.stream;

  Map<String, dynamic>? _pendingTap;

  /// The notification tap that arrived before anything was listening, cleared
  /// on read.
  Map<String, dynamic>? takePendingTap() {
    final tap = _pendingTap;
    _pendingTap = null;
    return tap;
  }

  void _emitTap(Map<String, dynamic> data) {
    if (_notificationTapController.hasListener) {
      _notificationTapController.add(data);
    } else {
      _pendingTap = data;
    }
  }

  // Chat notification taps
  final _chatTapController = StreamController<void>.broadcast();
  String? _pendingChatOrderId;

  /// Fires when a chat notification was tapped.
  Stream<void> get onChatTap => _chatTapController.stream;

  /// The order whose chat notification was tapped, cleared on read.
  String? takePendingChatOrderId() {
    final id = _pendingChatOrderId;
    _pendingChatOrderId = null;
    return id;
  }

  /// Returns true if [data] is a chat notification (and so is handled here and
  /// must not reach the incoming-order controller).
  bool _routeIfChat(Map<String, dynamic> data) {
    if ((data['type'] ?? '').toString() != 'chat_message') return false;
    final orderId = (data['orderId'] ?? data['orderMongoId'] ?? '')
        .toString()
        .trim();
    // A support chat has no order id; there is nothing to open for it here.
    if (orderId.isNotEmpty) {
      _pendingChatOrderId = orderId;
      _chatTapController.add(null);
    }
    return true;
  }

  Stream<Map<String, dynamic>> get onNotificationReceived =>
      _notificationReceivedController.stream;

  static const _channel = AndroidNotificationChannel(
    'orders_channel',
    'Order Updates',
    description: 'New order alerts and delivery status updates',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  Future<void> initialize() async {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    const androidInit = AndroidInitializationSettings(
      '@drawable/ic_stat_fudron',
    );
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          backgroundNotificationResponseHandler,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(_channel);
      await androidPlugin?.createNotificationChannel(_highImportanceChannel);
      await androidPlugin?.createNotificationChannel(_incomingOrdersChannel);
      await androidPlugin?.createNotificationChannel(_incomingOrdersChannelV3);
    }

    // Listeners and the cold-start tap are wired BEFORE any permission screen.

    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    final launchResponse = launchDetails?.notificationResponse;
    if ((launchDetails?.didNotificationLaunchApp ?? false) &&
        launchResponse != null) {
      _handleNotificationResponse(launchResponse);
    }

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpen);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) _handleNotificationOpen(initialMessage);

    FirebaseMessaging.instance.onTokenRefresh.listen(_saveToken);

    // Last, and never awaited: missing permissions must not hold back anything
    // above.
    unawaited(
      ensureAndroidAlertPermissions().catchError((Object e) {
        debugPrint('[FCM] alert permission check failed: $e');
      }),
    );
  }

  /// Re-checked on every cold start AND every app resume (see main.dart's
  /// `didChangeAppLifecycleState`), not just once at cold start.
  Future<void> ensureAndroidAlertPermissions() async {
    if (!Platform.isAndroid) return;

    // Overlay permission — only open Settings if not already granted.
    try {
      final hasOverlay = await NewOrderOverlayBridge.hasOverlayPermission();
      if (!hasOverlay) {
        await NewOrderOverlayBridge.requestOverlayPermission();
      }
    } catch (e) {
      debugPrint('[FCM] Error checking overlay permission: $e');
    }
  }

  /// Routes a notification interaction: an Accept/Reject action button, or a
  /// plain tap on the notification body.
  void _handleNotificationResponse(NotificationResponse response) async {
    final payload = response.payload;
    final actionId = response.actionId;

    if (actionId == 'accept') {
      final orderId = _orderIdFromPayload(payload);
      if (orderId != null && NewOrderOverlayBridge.requestAccept(orderId)) {
        await clearIncomingOfferAlert([orderId]);
        return;
      }
      if (orderId != null) {
        await _respondToOrder(orderId: orderId, accept: true);
        await clearIncomingOfferAlert([orderId]);
      }
      if (payload != null) _handleLocalNotificationPayload(payload);
      return;
    }

    if (actionId == 'reject') {
      final orderId = _orderIdFromPayload(payload);
      if (orderId != null) await clearIncomingOfferAlert([orderId]);
      if (payload != null) _handleLocalNotificationPayload(payload);
      return;
    }

    if (payload != null) _handleLocalNotificationPayload(payload);
  }

  String? _orderIdFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        final id = (decoded['orderMongoId'] ?? decoded['orderId'])?.toString();
        return (id == null || id.isEmpty) ? null : id;
      }
    } catch (_) {
      // Legacy bare-orderId payload.
    }
    return payload;
  }

  Future<void> _respondToOrder({
    required String orderId,
    required bool accept,
  }) async {
    try {
      await _dio.patch(
        accept
            ? ApiEndpoints.orderAccept(orderId)
            : ApiEndpoints.orderReject(orderId),
      );
    } catch (_) {
      // Best-effort: the offer may already have expired or gone to another
      // rider.
    }
  }

  void _handleLocalNotificationPayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        final data = Map<String, dynamic>.from(decoded);
        if (_routeIfChat(data)) return;
        _emitTap(data);
        return;
      }
    } catch (_) {
      // Not JSON — fall through to the legacy plain-orderId form.
    }
    _emitTap({'orderId': payload});
  }

  Future<void> clearIncomingOfferAlert(Iterable<String?> ids) async {
    final list = ids
        .map((id) => id?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    if (list.isEmpty) return;
    await NewOrderOverlayBridge.dismissOverlay(orderIds: list);
    for (final id in list) {
      try {
        await _localNotifications.cancel(incomingOrderNotificationId(id));
      } catch (_) {}
      await cancelFcmTrayCopy(id);
    }
  }

  Future<void> registerToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _saveToken(token);
  }

  Future<void> _saveToken(String token) async {
    await _tokenStorage.saveFcmToken(token);
    try {
      await _dio.post(
        ApiEndpoints.fcmTokenSaveMobile,
        data: {'token': token, 'platform': 'mobile'},
      );
    } catch (_) {
      // Best-effort — token is also sent at OTP verify / registration.
    }
  }

  /// Unsubscribes this device from pushes for the account being signed out.
  Future<void> removeToken() async {
    String? token = await _tokenStorage.getFcmToken();
    if (token == null || token.isEmpty) {
      try {
        token = await FirebaseMessaging.instance.getToken();
      } catch (_) {
        token = null;
      }
    }

    try {
      await _dio.delete(
        ApiEndpoints.fcmTokenRemove,
        data: (token != null && token.isNotEmpty)
            ? {'token': token, 'platform': 'mobile'}
            : null,
      );
    } catch (_) {
      // Ignore — logging out locally regardless.
    }
    try {
      // Force Firebase to invalidate this token locally.
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }

  void _showForegroundNotification(RemoteMessage message) {
    _notificationReceivedController.add(message.data);

    // Foreground gets the same withdrawal.
    if (message.data['type'] == 'order_taken') {
      final orderId = _orderIdOf(message.data);
      if (orderId != null) {
        // Only this order's alerts — not an overlay showing another offer.
        unawaited(
          clearIncomingOfferAlert([
            orderId,
            message.data['orderId']?.toString(),
            message.data['orderDisplayId']?.toString(),
          ]),
        );
      }
      return;
    }

    if (_isOrderOffer(message.data['type'])) {
      if (RiderCapacityCache.current == false) return;
      // The app is on screen: the in-app card (fed by the stream above) owns
      // this offer and rings for it.
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        return;
      }
      // Declined earlier: the backend keeps re-offering it until someone else
      // takes it; the in-app card skips it the same way.
      if (RejectedOffersStore.contains(_orderIdOf(message.data)) ||
          RejectedOffersStore.contains(message.data['orderId']?.toString())) {
        return;
      }
      final pickup =
          message.data['pickupAddress'] as String? ??
          message.data['restaurantName'] as String? ??
          'Restaurant';
      final drop =
          message.data['dropAddress'] as String? ??
          message.data['customerAddress'] as String? ??
          'Customer';
      final price =
          message.data['price'] as String? ??
          message.data['earnings'] as String? ??
          '';
      final distance =
          message.data['distance'] as String? ??
          message.data['tripDistanceKm'] as String? ??
          '';
      final body = BusinessSettingsCache.current.showEarning
          ? 'From: $pickup\nTo: $drop\nEarnings: ₹$price${_tipSuffix(message.data)} | Dist: ${distance}km'
          : 'From: $pickup\nTo: $drop\nDist: ${distance}km';
      final orderId = _orderIdOf(message.data) ?? '';

      _localNotifications.show(
        incomingOrderNotificationId(orderId),
        message.data['restaurantName'] as String? ?? 'New order available!',
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _incomingOrdersChannel.id,
            _incomingOrdersChannel.name,
            channelDescription: _incomingOrdersChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.call,
            fullScreenIntent: true,
            ongoing: true,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('tujh_bin'),
            enableVibration: true,
            styleInformation: BigTextStyleInformation(body),
            actions: const <AndroidNotificationAction>[
              AndroidNotificationAction(
                'accept',
                'Accept',
                showsUserInterface: true,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                'reject',
                'Reject',
                showsUserInterface: true,
                cancelNotification: true,
              ),
            ],
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
      return;
    }

    unawaited(_showGenericForeground(message));
  }

  Future<void> _showGenericForeground(RemoteMessage message) async {
    final notification = message.notification;
    final title =
        notification?.title ??
        message.data['title']?.toString() ??
        'Fudron Partner Update';
    final body = await _withDeliveryTime(
      message.data,
      notification?.body ??
          message.data['body']?.toString() ??
          'New update received',
    );
    final notificationId =
        ((message.messageId?.hashCode ?? message.hashCode)) & 0x7fffffff;

    await _localNotifications.show(
      notificationId,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@drawable/ic_stat_fudron',
          color: const Color(0xFFCD1818),
          playSound: true,
          enableVibration: true,
          // Two lines (message + "Delivered in X mins") need the big style.
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleNotificationOpen(RemoteMessage message) {
    if (_routeIfChat(message.data)) return;
    _emitTap(message.data);
  }

  void dispose() {
    _chatTapController.close();
    _notificationTapController.close();
    _notificationReceivedController.close();
  }
}

final fcmServiceProvider = Provider<FcmService>((ref) {
  final service = FcmService(
    ref.read(dioProvider),
    ref.read(tokenStorageProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
