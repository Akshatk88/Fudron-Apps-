import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/router/app_router.dart';
import 'package:food_user_application/core/services/local_notification_service.dart';
import 'package:food_user_application/core/services/new_order_action_channel.dart';
import 'package:food_user_application/core/services/order_resolution_tracker.dart';
import 'package:food_user_application/core/utils/order_reference_text.dart';
import 'package:food_user_application/features/business_settings/data/business_settings_repository.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/views/incoming_order_dialog.dart';

/// Central service responsible for handling new incoming order alerts across
/// all transports (Socket.IO, FCM push, or order polling).
const _noOrderHomePaths = {
  '/',
  '/onboarding',
  '/login',
  '/register',
  '/application-status',
};

/// A new order arrived: leave whatever screen is open and go to the Orders
/// home, where the incoming order popup is shown.
void goHomeForNewOrder(BuildContext context) {
  if (!context.mounted || incomingOrderQueue.showing != null) return;
  try {
    final router = GoRouter.of(context);
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (_noOrderHomePaths.contains(path) || path.startsWith('/register')) {
      return;
    }
    // Close a sheet/dialog left open on the Orders screen itself.
    final nav = rootNavigatorKey.currentState;
    if (path == '/orders') {
      nav?.popUntil((route) => route is PageRoute || route.isFirst);
      return;
    }
    router.go('/orders');
  } catch (e) {
    debugPrint('[OrderAlert] go home for new order failed: $e');
  }
}

class OrderAlertService {
  OrderAlertService(this._ref);

  final Ref _ref;
  final Map<String, DateTime> _recentAlerts = {};
  String? _currentlyRingingOrderId;

  String? get currentlyRingingOrderId => _currentlyRingingOrderId;

  static const _validNewOrderTypes = {
    'new_order',
    'order_created',
    'order_placed',
    'order_received',
    'neworder',
    'new_order_available',
  };

  /// Handles an incoming order alert from Socket.IO, FCM, or polling.
  Future<void> handleNewOrder(Map<String, dynamic> rawData) async {
    final type = (rawData['type'] ?? rawData['eventType'] ?? rawData['event'])
        ?.toString()
        .toLowerCase()
        .trim();
    if (type != null &&
        type.isNotEmpty &&
        !_validNewOrderTypes.contains(type)) {
      if (kDebugMode) {
        debugPrint('[OrderAlertService] Skipped: non-new-order type $type');
      }
      return;
    }

    // A scheduled order is held until its release time (~40 min before the
    // slot); the server only alerts from then on.
    if (_isHeldScheduledOrder(rawData)) {
      if (kDebugMode) {
        debugPrint(
          '[OrderAlertService] Skipped: scheduled order not released yet',
        );
      }
      return;
    }

    final allIds = _extractAllOrderIds(rawData);
    if (allIds.isEmpty) {
      if (kDebugMode) {
        debugPrint('[OrderAlertService] Skipped: no valid orderId in $rawData');
      }
      return;
    }

    // Deduplicate: an order rings once.
    final now = DateTime.now();
    final isDuplicate = allIds.any((id) {
      final lastAlert = _recentAlerts[id];
      return lastAlert != null && now.difference(lastAlert) < _alertMemory;
    });

    if (isDuplicate) {
      if (kDebugMode) {
        debugPrint(
          '[OrderAlertService] Deduplicated alert for order IDs: $allIds',
        );
      }
      return;
    }

    for (final id in allIds) {
      _recentAlerts[id] = now;
    }
    _cleanOldAlerts();

    // Already answered (accepted / preparing / cancelled …) — never ring again.
    if (_alreadyHandled(allIds)) {
      if (kDebugMode) {
        debugPrint(
          '[OrderAlertService] Skipped: order already handled $allIds',
        );
      }
      return;
    }

    final orderId = allIds.first;
    _currentlyRingingOrderId = orderId;
    if (kDebugMode) {
      debugPrint(
        '[OrderAlertService] Triggering new order alert for: $orderId (aliases: $allIds)',
      );
    }

    final stringData = <String, String>{};
    rawData.forEach((k, v) {
      if (v != null) stringData[k] = v.toString();
    });
    stringData['orderId'] = orderId;
    stringData['type'] = 'new_order';

    final finance = rawData['finance'];
    if ((stringData['restaurantEarning'] ?? '').isEmpty && finance is Map) {
      final netPayout = finance['netPayout'];
      if (netPayout != null) stringData['restaurantEarning'] = '$netPayout';
    }

    final arrivesConfirmed = _arrivesConfirmed(rawData);

    final fssaiWarning = fssaiWarningText(rawData['fssaiWarning']);
    if (fssaiWarning.isNotEmpty) {
      stringData['fssaiWarning'] = fssaiWarning;
    } else {
      stringData.remove('fssaiWarning');
    }

    final title = stringData['title']?.isNotEmpty == true
        ? stringData['title']!
        : 'New Order Received!';
    final customerName = stringData['customerName'];
    final earning = stringData['restaurantEarning'];
    final total = stringData['total'] ?? stringData['amount'];
    final body = stringData['body']?.isNotEmpty == true
        ? stringData['body']!
        : [
            if (customerName != null && customerName.isNotEmpty)
              'Customer: $customerName',
            if (earning != null && earning.isNotEmpty)
              'You earn: Rs.$earning'
            else if (total != null && total.isNotEmpty)
              // The socket's `total` is the kitchen bill, not what the customer
              // paid.
              'Order value: Rs.$total',
            arrivesConfirmed
                ? 'Confirmed — tap to start preparing'
                : 'Tap or choose Accept/Reject',
            // The push body already ends with " ⚠ <message>".
            if (fssaiWarning.isNotEmpty) '⚠ $fssaiWarning',
          ].join(' · ');

    stringData['title'] = humanizeOrderReferences(
      title,
      codeFor: OrderCodeCache.lookup,
    );
    stringData['body'] = humanizeOrderReferences(
      body,
      codeFor: OrderCodeCache.lookup,
    );

    // 1.
    if (arrivesConfirmed) {
      // No Accept/Reject actions and no alarm that only an answer stops.
      await LocalNotificationService.instance.show(
        title: title,
        body: body,
        payload: '{"type":"new_order","orderId":"$orderId"}',
      );
    } else if (Platform.isAndroid) {
      try {
        await NewOrderActionChannel.showAlert(stringData);
      } catch (_) {
        await LocalNotificationService.instance.show(
          title: title,
          body: body,
          payload: '{"type":"new_order","orderId":"$orderId"}',
          isNewOrder: true,
          fullScreenIntent: true,
        );
        await NewOrderActionChannel.startSound(orderId, ringMillis: 60000);
      }
    } else {
      await LocalNotificationService.instance.show(
        title: title,
        body: body,
        payload: '{"type":"new_order","orderId":"$orderId"}',
        isNewOrder: true,
        fullScreenIntent: true,
      );
      await NewOrderActionChannel.startSound(orderId, ringMillis: 60000);
    }

    // 3.
    try {
      unawaited(_ref.read(liveOrdersControllerProvider.notifier).refresh());
    } catch (_) {}

    // 4.
    final context = rootNavigatorKey.currentContext;
    final inForeground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (inForeground && context != null && context.mounted) {
      goHomeForNewOrder(context);
      unawaited(
        showIncomingOrderDialog(
          context,
          orderId: orderId,
          fssaiWarning: fssaiWarning,
        ),
      );
    }
  }

  /// The FSSAI grace warning carried by a new-order event: the object's
  /// `message` (socket) or the string itself (push).
  @visibleForTesting
  static String fssaiWarningText(Object? raw) {
    if (raw is Map) {
      final message = raw['message'];
      return message == null ? '' : message.toString().trim();
    }
    if (raw is String) {
      final text = raw.trim();
      return text == 'null' ? '' : text;
    }
    return '';
  }

  /// Stop ringing sound and dismiss system notification for an order.
  Future<void> stopAlert([String? orderId]) async {
    final id = orderId?.trim();
    _currentlyRingingOrderId = null;
    if (id != null && id.isNotEmpty) incomingOrderQueue.remove(id);
    await NewOrderActionChannel.stopSound();
    if (id != null && id.isNotEmpty) {
      await NewOrderActionChannel.dismiss(id);
      await _resumeRingForPending(except: id);
    }
  }

  Future<void> orderAnswered(String orderId) async {
    OrderResolutionTracker.markResolved(orderId);
    incomingOrderQueue.remove(orderId);
    if (_currentlyRingingOrderId == orderId) _currentlyRingingOrderId = null;
    await NewOrderActionChannel.dismiss(orderId); // also stops the ring
    await _resumeRingForPending(except: orderId);
  }

  /// How long a new order rings natively (matches the in-app ring).
  static const _ringWindow = Duration(seconds: 60);

  Future<void> _resumeRingForPending({required String except}) async {
    final open = incomingOrderQueue.showing;
    if (open != null &&
        open != except &&
        !OrderResolutionTracker.isResolved(open)) {
      await NewOrderActionChannel.startSound(open);
      return;
    }
    final orders = _ref.read(liveOrdersControllerProvider).value;
    final next = pendingRingOrder(
      orders ?? const [],
      alertedAt: _recentAlerts,
      except: except,
      now: DateTime.now(),
      window: _ringWindow,
    );
    if (next == null) return;
    await NewOrderActionChannel.startSound(
      next.orderId,
      ringMillis: next.remaining.inMilliseconds,
    );
  }

  /// The first order in [orders] that still needs an answer and was alerted
  /// less than [window] ago, with how much of its ring is left; null when none.
  @visibleForTesting
  static ({String orderId, Duration remaining})? pendingRingOrder(
    List<OrderModel> orders, {
    required Map<String, DateTime> alertedAt,
    required String except,
    required DateTime now,
    required Duration window,
  }) {
    for (final o in orders) {
      if (o.id == except || o.displayId == except) continue;
      if (!const {'created', 'placed', 'pending'}.contains(o.orderStatus) ||
          o.isAwaitingRelease ||
          OrderResolutionTracker.isResolved(o.id) ||
          OrderResolutionTracker.isResolved(o.displayId)) {
        continue;
      }
      final at = alertedAt[o.id] ?? alertedAt[o.displayId];
      if (at == null) continue;
      final remaining = window - now.difference(at);
      if (remaining <= Duration.zero) continue;
      return (orderId: o.id, remaining: remaining);
    }
    return null;
  }

  /// True when Business Settings have delivery orders confirmed by the
  /// deliveryman and this is a delivery order (takeaway orders still wait for
  /// the restaurant).
  bool _arrivesConfirmed(Map<String, dynamic> data) {
    final needsAcceptance = data['needsAcceptance']
        ?.toString()
        .trim()
        .toLowerCase();
    if (needsAcceptance == 'false') return true;
    if (needsAcceptance == 'true') return false;
    final settings = _ref.read(restaurantBusinessSettingsProvider).value;
    if (settings == null || !settings.confirmedByDeliveryman) return false;
    Map<String, dynamic>? asMap(dynamic val) {
      if (val is Map) return Map<String, dynamic>.from(val);
      if (val is String && val.trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(val);
          if (decoded is Map) return Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      return null;
    }

    String? status;
    String? type;
    for (final map in [data, asMap(data['order']), asMap(data['data'])]) {
      final s = map?['orderStatus']?.toString().trim().toLowerCase();
      final t = map?['orderType']?.toString().trim().toLowerCase();
      if (status == null && s != null && s.isNotEmpty) status = s;
      if (type == null && t != null && t.isNotEmpty) type = t;
    }
    if (type == 'takeaway') return false;
    return status == null || status == 'confirmed';
  }

  /// True when the payload (or its nested `order`/`data` map) carries a
  /// `releaseAt` that is still clearly in the future.
  bool _isHeldScheduledOrder(Map<String, dynamic> data) {
    Map<String, dynamic>? asMap(dynamic val) {
      if (val is Map) return Map<String, dynamic>.from(val);
      if (val is String && val.trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(val);
          if (decoded is Map) return Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      return null;
    }

    final now = DateTime.now().add(const Duration(minutes: 2));
    for (final map in [data, asMap(data['order']), asMap(data['data'])]) {
      final releaseAt = DateTime.tryParse((map?['releaseAt'] ?? '').toString());
      if (releaseAt != null && releaseAt.isAfter(now)) return true;
    }
    return false;
  }

  static const _alertMemory = Duration(hours: 6);

  /// True when the loaded live list already has this order past "new".
  bool _alreadyHandled(Set<String> ids) {
    final orders = _ref.read(liveOrdersControllerProvider).value;
    if (orders == null) return false;
    for (final o in orders) {
      if (ids.contains(o.id) || ids.contains(o.displayId)) {
        return o.restaurantBucket != 'new';
      }
    }
    return false;
  }

  void _cleanOldAlerts() {
    final threshold = DateTime.now().subtract(_alertMemory);
    _recentAlerts.removeWhere((_, time) => time.isBefore(threshold));
  }

  Set<String> _extractAllOrderIds(Map<String, dynamic> data) {
    Map<String, dynamic>? tryParseMap(dynamic val) {
      if (val is Map) return Map<String, dynamic>.from(val);
      if (val is String &&
          val.trim().startsWith('{') &&
          val.trim().endsWith('}')) {
        try {
          final decoded = jsonDecode(val);
          if (decoded is Map) return Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      return null;
    }

    final orderMap = tryParseMap(data['order']);
    final dataMap = tryParseMap(data['data']);

    final candidates = [
      data['orderMongoId'],
      data['orderId'],
      data['order_id'],
      data['_id'],
      data['id'],
      data['orderDisplayId'],
      data['orderNumber'],
      data['order_number'],
      if (orderMap != null) ...[
        orderMap['_id'],
        orderMap['id'],
        orderMap['orderId'],
        orderMap['order_id'],
        orderMap['orderMongoId'],
        orderMap['orderDisplayId'],
        orderMap['orderNumber'],
      ],
      if (dataMap != null) ...[
        dataMap['_id'],
        dataMap['id'],
        dataMap['orderId'],
        dataMap['order_id'],
        dataMap['orderMongoId'],
        dataMap['orderDisplayId'],
        dataMap['orderNumber'],
      ],
    ];

    final ids = <String>{};
    for (final c in candidates) {
      final s = c?.toString().trim();
      if (s != null && s.isNotEmpty) ids.add(s);
    }
    return ids;
  }
}

final orderAlertServiceProvider = Provider<OrderAlertService>((ref) {
  return OrderAlertService(ref);
});
