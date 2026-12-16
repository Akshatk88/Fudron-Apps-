import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/services/app_messenger.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/new_order_overlay_bridge.dart';
import '../../../core/services/socket_service.dart';
import '../data/models/delivery_order.dart';
import 'offer_queue.dart';
import 'orders_controller.dart';
import 'orders_state.dart';
import 'rejected_offers_store.dart';

/// Single source of truth for the full-screen incoming-order alert.
class IncomingOrderController extends Notifier<DeliveryOrder?> {
  StreamSubscription<Map<String, dynamic>>? _socketSub;
  StreamSubscription<Map<String, dynamic>>? _fcmReceivedSub;
  StreamSubscription<Map<String, dynamic>>? _fcmTapSub;
  StreamSubscription<Map<String, dynamic>>? _orderClaimedSub;
  StreamSubscription<Map<String, dynamic>>? _orderDeassignedSub;
  StreamSubscription<Map<String, dynamic>>? _orderStatusUpdateSub;

  final Set<String> _resolvedOrderIds = {};

  final Map<String, DateTime> _recentlyDeclinedOrderTimes = {};

  // Orders the rider actively turned down.
  final Map<String, DateTime> _declinedByRiderAt = {};
  static const _declinedByRiderMemory = Duration(minutes: 30);

  /// Offers waiting behind the one on screen.
  final OfferQueue _queue = OfferQueue();

  /// While an accept is on its way the next offer waits: the accept may fill
  /// the rider's last slot, and the server would refuse the next one anyway.
  int _acceptsInFlight = 0;
  bool _showNextScheduled = false;

  @override
  DeliveryOrder? build() {
    final socket = ref.read(socketServiceProvider);
    _socketSub = socket.onNewOrderAvailable.listen(_onRealtimePayload);
    _orderClaimedSub = socket.onOrderClaimed.listen(_autoDismissIfMatch);
    _orderDeassignedSub = socket.onOrderDeassigned.listen(_autoDismissIfMatch);
    _orderStatusUpdateSub = socket.onOrderStatusUpdate.listen(
      _onOrderStatusUpdate,
    );

    final fcm = ref.read(fcmServiceProvider);
    _fcmReceivedSub = fcm.onNotificationReceived.listen(_onRealtimePayload);
    _fcmTapSub = fcm.onNotificationTap.listen(_onRealtimePayload);

    ref.listen<OrdersState>(ordersControllerProvider, (_, next) {
      _onOrdersChanged(next);
    });

    // Rejections saved by an earlier run, so a re-offer is recognised.
    unawaited(RejectedOffersStore.ensureLoaded());

    final pendingTap = fcm.takePendingTap();
    if (pendingTap != null) {
      Future.microtask(() => _onRealtimePayload(pendingTap));
    }

    ref.onDispose(() {
      _socketSub?.cancel();
      _fcmReceivedSub?.cancel();
      _fcmTapSub?.cancel();
      _orderClaimedSub?.cancel();
      _orderDeassignedSub?.cancel();
      _orderStatusUpdateSub?.cancel();
      _queue.clear();
    });

    return null;
  }

  /// Every id a payload may name the order by (Mongo `_id`, order code).
  static Set<String> _idsOf(Map<String, dynamic> data) => {
    for (final key in const [
      'orderMongoId',
      'id',
      '_id',
      'orderId',
      'orderDisplayId',
    ])
      if ((data[key]?.toString().trim() ?? '').isNotEmpty)
        data[key].toString().trim(),
  };

  bool _isResolved(Iterable<String?> ids) =>
      ids.any((id) => id != null && _resolvedOrderIds.contains(id));

  void _onRealtimePayload(Map<String, dynamic> data) {
    if (data['type'] == 'order_taken') {
      _withdraw(data);
      return;
    }
    // Accept new_order, new_order_available, or empty type (direct socket
    // payload)
    if (data['type'] != null &&
        data['type'] != 'new_order' &&
        data['type'] != 'new_order_available') {
      return;
    }
    final orderId =
        (data['orderMongoId'] ?? data['id'] ?? data['_id'] ?? data['orderId'])
            ?.toString();
    if (orderId == null || orderId.isEmpty) return;
    final ids = _idsOf(data)..add(orderId);

    _pruneMemory();

    if (_isResolved(ids)) {
      debugPrint(
        '[IncomingOrderController] Skipping incoming offer: $orderId already resolved',
      );
      return;
    }

    final turnedDownAt = _declinedByRiderAt[orderId];
    if (turnedDownAt != null &&
        DateTime.now().difference(turnedDownAt) < _declinedByRiderMemory) {
      return;
    }

    if (_wasRejected(data, orderId)) {
      debugPrint(
        '[IncomingOrderController] Skipping incoming offer: $orderId was rejected by this rider',
      );
      return;
    }

    final declinedAt = _recentlyDeclinedOrderTimes[orderId];
    if (declinedAt != null &&
        DateTime.now().difference(declinedAt).inSeconds < 20) {
      return;
    }

    final current = state;
    if (current != null && OfferQueue.matches(current, ids)) {
      // The FCM push for an offer carries only ids; the socket offer for the
      // same order carries the details.
      final richer = DeliveryOrder.fromRealtimePayload(data);
      if (current.restaurant.name.isEmpty &&
          richer.restaurant.name.isNotEmpty) {
        state = richer;
        _raiseOverlay(richer, data);
      }
      return;
    }
    final order = DeliveryOrder.fromRealtimePayload(data);
    if (current != null) {
      // Another offer is on screen: this one waits its turn (a copy of an offer
      // already waiting is merged, not queued twice).
      if (!_isHeld([order.id, order.orderCode])) _queue.add(order);
      return;
    }
    show(order);
    if (state?.id == order.id) _raiseOverlay(order, data);
  }

  /// App in background: the in-app card is invisible, so raise (or refresh) the
  /// native overlay too.
  void _raiseOverlay(DeliveryOrder order, Map<String, dynamic> data) {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      final deadline = order.acceptanceDeadlineAt;
      unawaited(
        NewOrderOverlayBridge.showOverlay({
          // A queued offer shown later has no raw payload: give the overlay its
          // remaining time so its countdown matches the card's.
          if (data.isEmpty && deadline != null)
            'offerTimeoutSec': deadline.difference(DateTime.now()).inSeconds,
          ...data,
          'orderId': order.id,
          'orderMongoId': order.id,
          'orderDisplayId': order.orderCode,
          'restaurantName': order.restaurant.name,
          'restaurantAddress': order.restaurant.address,
          'customerAddress': order.deliveryAddress.fullAddress,
          'riderEarning': order.riderEarning,
          'total': order.total,
          if (order.tripDistanceKm != null)
            'tripDistanceKm': order.tripDistanceKm,
          if (order.tripDurationMins != null)
            'tripDurationMins': order.tripDurationMins,
          if (order.restaurant.location != null) ...{
            'pickupLat': order.restaurant.location!.lat,
            'pickupLng': order.restaurant.location!.lng,
          },
          if (order.deliveryAddress.location != null) ...{
            'dropLat': order.deliveryAddress.location!.lat,
            'dropLng': order.deliveryAddress.location!.lng,
          },
        }),
      );
    }
  }

  /// Takes down the overlay / notifications raised for [order] only — never an
  /// alert some other offer is showing.
  void _clearAlerts(Iterable<String?> ids) {
    unawaited(ref.read(fcmServiceProvider).clearIncomingOfferAlert(ids));
  }

  /// Whether the rider already holds the order named by [ids].
  bool _isHeld(Iterable<String?> ids) {
    final orders = ref.read(ordersControllerProvider);
    if (orders is! OrdersLoaded) return false;
    return orders.activeOrders.any((o) => OfferQueue.matches(o, ids));
  }

  /// Offers are only surfaced while the rider has room for another delivery.
  bool _canShowOffer(DeliveryOrder order) {
    final orders = ref.read(ordersControllerProvider);
    if (orders is! OrdersLoaded) return true;
    if (_isHeld([order.id, order.orderCode])) return false;
    return orders.canAcceptMore != false;
  }

  void _onOrdersChanged(OrdersState next) {
    if (next is! OrdersLoaded) return;
    final current = state;
    if (current != null) {
      if (_isHeld([current.id, current.orderCode])) {
        // Accepted another way (overlay, notification action): nothing to ask.
        markResolved(current.id);
      } else if (next.canAcceptMore == false && _acceptsInFlight == 0) {
        // The rider just reached the order limit (e.g. an admin assignment):
        // the server would refuse this accept.
        state = null;
        _clearAlerts([current.id, current.orderCode]);
        _queue.add(current);
      }
      return;
    }
    if (next.canAcceptMore != false) _scheduleShowNext();
  }

  /// Shows the next waiting offer once the screen is free.
  void _scheduleShowNext() {
    if (_showNextScheduled || _queue.isEmpty) return;
    _showNextScheduled = true;
    Future.microtask(() {
      _showNextScheduled = false;
      _showNext();
    });
  }

  void _showNext() {
    if (state != null || _acceptsInFlight > 0 || _queue.isEmpty) return;
    final orders = ref.read(ordersControllerProvider);
    if (orders is OrdersLoaded && orders.canAcceptMore == false) return;
    final now = DateTime.now();
    final next = _queue.takeNext(
      discard: (o) {
        final ids = [o.id, o.orderCode];
        if (_isResolved(ids) || _isHeld(ids)) return true;
        if (RejectedOffersStore.contains(o.id) ||
            RejectedOffersStore.contains(o.orderCode)) {
          return true;
        }
        final turnedDownAt = _declinedByRiderAt[o.id];
        if (turnedDownAt != null &&
            now.difference(turnedDownAt) < _declinedByRiderMemory) {
          return true;
        }
        final declinedAt = _recentlyDeclinedOrderTimes[o.id];
        return declinedAt != null && now.difference(declinedAt).inSeconds < 20;
      },
    );
    if (next == null) return;
    state = next;
    _raiseOverlay(next, const <String, dynamic>{});
  }

  /// Forgets old entries so a long shift with many offers doesn't keep growing
  /// these maps.
  void _pruneMemory() {
    final now = DateTime.now();
    if (_recentlyDeclinedOrderTimes.length > 100) {
      _recentlyDeclinedOrderTimes.removeWhere(
        (_, at) => now.difference(at).inSeconds >= 20,
      );
    }
    if (_declinedByRiderAt.length > 100) {
      _declinedByRiderAt.removeWhere(
        (_, at) => now.difference(at) >= _declinedByRiderMemory,
      );
    }
  }

  void _withdraw(Map<String, dynamic> data) {
    final orderId =
        (data['orderMongoId'] ?? data['id'] ?? data['orderId'] ?? data['_id'])
            ?.toString();
    if (orderId == null || orderId.isEmpty) return;
    final ids = _idsOf(data)..add(orderId);

    _resolvedOrderIds.addAll(ids);
    _queue.removeWhereIds(ids);
    _recentlyDeclinedOrderTimes[orderId] = DateTime.now();
    _clearAlerts(ids);
    final current = state;
    if (current != null && OfferQueue.matches(current, ids)) {
      state = null;
      _scheduleShowNext();
    }
  }

  void _onOrderStatusUpdate(Map<String, dynamic> data) {
    // Backend payloads carry `orderStatus` (e.g. `cancelled_by_user`).
    final status = (data['orderStatus'] ?? data['status'])
        ?.toString()
        .toLowerCase();
    if (status == null) return;
    if (status.startsWith('cancel') ||
        status == 'order_cancelled' ||
        status == 'claimed') {
      _withdraw(data);
    }
  }

  void _autoDismissIfMatch(Map<String, dynamic> data) => _withdraw(data);

  bool _wasRejected(Map<String, dynamic> data, String orderId) =>
      RejectedOffersStore.contains(orderId) ||
      RejectedOffersStore.contains(data['orderId']?.toString()) ||
      RejectedOffersStore.contains(data['orderDisplayId']?.toString());

  void markResolved(String orderId) {
    if (orderId.isEmpty) return;
    _resolvedOrderIds.add(orderId);
    _queue.removeWhereIds([orderId]);
    final current = state;
    if (current != null && OfferQueue.matches(current, [orderId])) {
      _resolvedOrderIds
        ..add(current.id)
        ..add(current.orderCode);
      state = null;
    }
    _scheduleShowNext();
  }

  void show(DeliveryOrder order) {
    if (_isResolved([order.id, order.orderCode])) {
      debugPrint(
        '[IncomingOrderController] Not showing card: order ${order.id} is already resolved',
      );
      return;
    }
    if (!_canShowOffer(order)) {
      debugPrint(
        '[IncomingOrderController] Not showing card: order ${order.id} — rider is at their order limit or already holds it',
      );
      return;
    }
    if (RejectedOffersStore.contains(order.id) ||
        RejectedOffersStore.contains(order.orderCode)) {
      debugPrint(
        '[IncomingOrderController] Not showing card: order ${order.id} was rejected by this rider',
      );
      return;
    }
    final current = state;
    if (current != null &&
        !OfferQueue.matches(current, [order.id, order.orderCode])) {
      // Never swap the card under the rider's finger: wait for this one.
      _queue.add(order);
      return;
    }
    state = order;
  }

  /// Brings the app to front with an offer card up: the native overlay for the
  /// same order would keep ringing over the in-app card, so take it down (the
  /// card rings itself).
  void onAppResumed() {
    final current = state;
    if (current == null) return;
    unawaited(
      NewOrderOverlayBridge.dismissOverlay(
        orderIds: [current.id, current.orderCode],
      ),
    );
  }

  Future<void> accept() async {
    final order = state;
    if (order == null) return;
    final orderId = order.id;
    _acceptsInFlight++;
    Result<DeliveryOrder, AppError> result;
    try {
      markResolved(orderId);
      _recentlyDeclinedOrderTimes.remove(orderId);
      _clearAlerts([orderId, order.orderCode]);
      state = null;
      result = await ref
          .read(ordersControllerProvider.notifier)
          .acceptOrder(orderId);
    } finally {
      _acceptsInFlight--;
    }
    reportAcceptResult(orderId, result);
  }

  /// Accepts [orderId] answered outside the in-app card (overlay or
  /// notification Accept).
  Future<void> acceptById(String orderId) async {
    if (orderId.isEmpty) return;
    _acceptsInFlight++;
    Result<DeliveryOrder, AppError> result;
    try {
      markResolved(orderId);
      _clearAlerts([orderId]);
      result = await ref
          .read(ordersControllerProvider.notifier)
          .acceptOrder(orderId);
    } finally {
      _acceptsInFlight--;
    }
    reportAcceptResult(orderId, result);
  }

  /// Handles the outcome of an accept, whichever path made it (the in-app card
  /// or the overlay hand-off).
  void reportAcceptResult(
    String orderId,
    Result<DeliveryOrder, AppError> result,
  ) {
    result.when(
      success: (_) {},
      failure: (error) {
        _resolvedOrderIds.remove(orderId);
        _recentlyDeclinedOrderTimes[orderId] = DateTime.now();
        showAppMessage(error.message);
      },
    );
    // The accept settled (and with it the rider's capacity): next offer.
    _scheduleShowNext();
  }

  /// The rider tapped Decline.
  Future<void> decline({String? reason}) async {
    final order = state;
    if (order == null) return;
    final orderId = order.id;
    markResolved(orderId);
    _recentlyDeclinedOrderTimes[orderId] = DateTime.now();
    _declinedByRiderAt[orderId] = DateTime.now();
    _clearAlerts([orderId, order.orderCode]);
    // The order code too: the push and the list may name it either way.
    await RejectedOffersStore.add({orderId, order.orderCode});
    await _sendReject(orderId, reason);
  }

  Future<void> _sendReject(String orderId, String? reason) async {
    try {
      final result = await ref
          .read(ordersControllerProvider.notifier)
          .rejectOrder(orderId, reason: reason);
      result.when(
        success: (_) {},
        failure: (e) =>
            debugPrint('[Decline] reject failed for $orderId: ${e.message}'),
      );
    } catch (e) {
      debugPrint('[Decline] reject failed for $orderId: $e');
    }
  }

  Future<void> declineById(String orderId, {String? reason}) async {
    markResolved(orderId);
    _recentlyDeclinedOrderTimes[orderId] = DateTime.now();
    _declinedByRiderAt[orderId] = DateTime.now();
    _clearAlerts([orderId]);
    await _sendReject(orderId, reason);
  }

  /// Countdown ran out client-side.
  Future<void> expire() async {
    final order = state;
    if (order == null) return;
    final orderId = order.id;
    markResolved(orderId);
    _recentlyDeclinedOrderTimes[orderId] = DateTime.now();
    _clearAlerts([orderId, order.orderCode]);
  }

  void dismiss() {
    final order = state;
    if (order == null) return;
    _clearAlerts([order.id, order.orderCode]);
    state = null;
    _scheduleShowNext();
  }
}

final incomingOrderControllerProvider =
    NotifierProvider<IncomingOrderController, DeliveryOrder?>(
      IncomingOrderController.new,
    );
