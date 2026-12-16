import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:food_user_application/core/services/order_notification_action_handler.dart';
import 'package:food_user_application/core/utils/order_reference_text.dart';

class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _defaultChannel = AndroidNotificationChannel(
    'default',
    'General notifications',
    description: 'Order updates and general alerts from Fudron Vendor.',
    importance: Importance.high,
  );

  /// The backend's FCM_DEFAULT_CHANNEL_ID.
  static const _highImportanceChannel = AndroidNotificationChannel(
    'high_importance_channel',
    'Order updates',
    description: 'Order status updates and alerts from Fudron Vendor.',
    importance: Importance.max,
  );

  static final _newOrderChannel = AndroidNotificationChannel(
    'new_order_channel_v3',
    'Order Alerts',
    description: 'High priority alerts for new orders with ringing sound.',
    importance: Importance.max,
    sound: const RawResourceAndroidNotificationSound('tujh_bin1'),
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 500, 250, 500, 250, 500]),
  );

  /// Backend explicitly sets androidChannelId: "new_order_channel" in FCM
  /// payload.
  static final _backendNewOrderChannel = AndroidNotificationChannel(
    'new_order_channel',
    'New Order Notifications',
    description: 'High priority alerts for new orders with ringing sound.',
    importance: Importance.max,
    sound: const RawResourceAndroidNotificationSound('tujh_bin1'),
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 500, 250, 500, 250, 500]),
  );

  /// Channel used by native Kotlin NewOrderNotifier (bumped to v6 — silent
  /// notification channel, USAGE_ALARM ringtone)
  static final _nativeNewOrderChannel = AndroidNotificationChannel(
    'new_order_ringing_v6',
    'New Order Ringing Alerts',
    description: 'High priority alarm alerts for incoming restaurant orders.',
    importance: Importance.max,
    playSound: false,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 500, 250, 500, 250, 500]),
  );

  static const _acceptOrderAction = AndroidNotificationAction(
    orderAcceptActionId,
    'Accept',
    showsUserInterface: true,
    cancelNotification: true,
  );

  // Reject opens the app too: a rejection needs a reason, and the reason dialog
  // is in the app.
  static const _rejectOrderAction = AndroidNotificationAction(
    orderRejectActionId,
    'Reject',
    showsUserInterface: true,
    cancelNotification: true,
  );

  /// [requestPermission] must be false when called from a background isolate.
  void Function(NotificationResponse response)? _onResponseCallback;

  Future<void> initialize({
    required void Function(NotificationResponse response) onResponse,
    bool requestPermission = true,
  }) async {
    _onResponseCallback = onResponse;
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        _onResponseCallback?.call(response);
      },
      onDidReceiveBackgroundNotificationResponse:
          notificationBackgroundResponseHandler,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_defaultChannel);
    await androidPlugin?.createNotificationChannel(_highImportanceChannel);
    await androidPlugin?.createNotificationChannel(_newOrderChannel);
    await androidPlugin?.createNotificationChannel(_backendNewOrderChannel);
    await androidPlugin?.createNotificationChannel(_nativeNewOrderChannel);

    _initialized = true;

    if (requestPermission) {
      try {
        await androidPlugin?.requestNotificationsPermission();

        await androidPlugin?.requestFullScreenIntentPermission();
      } catch (e) {
        // Never fatal: a denied or unavailable prompt must not stop us posting
        // notifications the user has already allowed.
        if (kDebugMode) debugPrint('requestNotificationsPermission failed: $e');
      }
    }
  }

  /// The interaction that launched the app, if any.
  Future<NotificationAppLaunchDetails?> launchDetails() =>
      _plugin.getNotificationAppLaunchDetails();

  /// Returns true only if the notification is actually on screen.
  Future<bool> show({
    required String title,
    required String body,
    String? payload,
    bool isNewOrder = false,
    // Only meaningful when [isNewOrder] is true.
    bool fullScreenIntent = true,
  }) async {
    if (!_initialized) {
      if (kDebugMode) {
        debugPrint('[LocalNotification] show() skipped — not initialized');
      }
      return false;
    }

    // Server texts can name an order by its internal Mongo id ("Order
    // #6650ab…"); show its code when known, else "your order".
    final shownTitle = humanizeOrderReferences(
      title,
      codeFor: OrderCodeCache.lookup,
    );
    final shownBody = humanizeOrderReferences(
      body,
      codeFor: OrderCodeCache.lookup,
    );
    final channel = isNewOrder ? _nativeNewOrderChannel : _defaultChannel;
    final useFullScreen = isNewOrder && fullScreenIntent;

    if (kDebugMode && isNewOrder) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await androidPlugin?.areNotificationsEnabled();
      debugPrint(
        '[LocalNotification] about to show new_order notification — '
        'channel: ${channel.id}, audio handled by NewOrderRingtone, '
        'actions: [Accept($orderAcceptActionId), Reject($orderRejectActionId)], '
        'notificationsEnabledAtOsLevel: $enabled',
      );
    }

    try {
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        shownTitle,
        shownBody,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: Priority.max,
            fullScreenIntent: useFullScreen,
            ongoing: useFullScreen,
            autoCancel: !useFullScreen,
            playSound: !isNewOrder,
            enableVibration: true,
            vibrationPattern: isNewOrder
                ? Int64List.fromList([0, 500, 250, 500, 250, 500])
                : null,
            visibility: NotificationVisibility.public,
            category: isNewOrder ? AndroidNotificationCategory.call : null,
            styleInformation: isNewOrder
                ? BigTextStyleInformation(shownBody)
                : null,
            actions: isNewOrder
                ? const [_acceptOrderAction, _rejectOrderAction]
                : null,
          ),
          iOS: DarwinNotificationDetails(
            sound: isNewOrder ? 'tujh_bin1.mp3' : null,
            presentSound: true,
            // Cuts through Focus modes and shows on the lock screen at full
            // prominence — matches the Android `max` importance channel.
            interruptionLevel: isNewOrder
                ? InterruptionLevel.timeSensitive
                : InterruptionLevel.active,
          ),
        ),
        payload: payload,
      );
      if (kDebugMode && isNewOrder) {
        debugPrint('[LocalNotification] new_order notification posted OK');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[LocalNotification] show() threw for isNewOrder=$isNewOrder: $e',
        );
      }
      return false;
    }
  }
}
