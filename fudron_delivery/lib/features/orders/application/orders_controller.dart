import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/utils/coalescing_runner.dart';
import '../data/models/delivery_order.dart';
import '../data/orders_repository.dart';
import 'delivery_timing_store.dart';
import 'orders_state.dart';
import 'rejected_offers_store.dart';
import 'rider_capacity_cache.dart';

class OrdersController extends Notifier<OrdersState> {
  late final OrdersRepository _repository;
  Timer? _pollTimer;
  StreamSubscription? _newOrderSub;
  StreamSubscription? _orderClaimedSub;
  StreamSubscription? _orderDeassignedSub;
  StreamSubscription? _orderStatusSub;
  StreamSubscription? _orderReadySub;
  StreamSubscription? _paymentReceivedSub;
  StreamSubscription? _connectionSub;

  late final CoalescingRunner _allRunner = CoalescingRunner(_doRefreshAll);
  late final CoalescingRunner _availableRunner = CoalescingRunner(
    _doRefreshAvailable,
  );
  late final CoalescingRunner _currentRunner = CoalescingRunner(
    _doRefreshCurrent,
  );

  /// Ticket of each `/orders/current` and `/orders/available` request, in the
  /// order they were sent, and the newest one whose answer was applied.
  int _tripTicket = 0;
  int _tripApplied = 0;
  int _availableTicket = 0;
  int _availableApplied = 0;

  final Set<String> _timedOrderIds = <String>{};

  /// Bumped whenever a local mutation (accept/status change/complete) is
  /// applied to state.
  int _mutationVersion = 0;

  /// Whether this session has written its first `canAcceptMore` over whatever a
  /// previous session left in [RiderCapacityCache].
  bool _capacitySynced = false;

  /// Orders whose live-tracking room this rider has joined.
  Set<String> _trackedOrderIds = <String>{};

  @override
  OrdersState build() {
    _repository = ref.read(ordersRepositoryProvider);

    final socket = ref.read(socketServiceProvider);
    _newOrderSub = socket.onNewOrderAvailable.listen(
      (_) => _availableRunner.schedule(),
    );
    _orderClaimedSub = socket.onOrderClaimed.listen(
      (_) => _availableRunner.schedule(),
    );
    // A deassigned order may be one we hold — re-read the active list too
    // (tracking for it is left by the diff in _setLoaded).
    _orderDeassignedSub = socket.onOrderDeassigned.listen(
      (_) => _allRunner.schedule(),
    );
    _orderStatusSub = socket.onOrderStatusUpdate.listen(
      (_) => _currentRunner.schedule(),
    );
    _orderReadySub = socket.onOrderReady.listen(
      (_) => _currentRunner.schedule(),
    );
    _paymentReceivedSub = socket.onPaymentReceived.listen(
      (_) => _currentRunner.schedule(),
    );
    // Resume live-location sharing for every active order after a reconnect.
    _connectionSub = socket.onConnectionChange.listen((connected) {
      if (!connected) return;
      for (final id in _trackedOrderIds) {
        socket.joinTracking(id);
      }
    });

    ref.onDispose(() {
      _pollTimer?.cancel();
      _lifecycle?.dispose();
      _lifecycle = null;
      _newOrderSub?.cancel();
      _orderClaimedSub?.cancel();
      _orderDeassignedSub?.cancel();
      _orderStatusSub?.cancel();
      _orderReadySub?.cancel();
      _paymentReceivedSub?.cancel();
      _connectionSub?.cancel();
      _allRunner.dispose();
      _availableRunner.dispose();
      _currentRunner.dispose();
    });

    return const OrdersInitial();
  }

  OrdersLoaded? get _loaded {
    final s = state;
    return s is OrdersLoaded ? s : null;
  }

  void _setLoaded(OrdersLoaded next) {
    if (state == next) return;
    if (!_capacitySynced || RiderCapacityCache.current != next.canAcceptMore) {
      _capacitySynced = true;
      unawaited(RiderCapacityCache.write(next.canAcceptMore));
    }
    state = next;
    _syncTracking(next.activeOrders);
    for (final o in next.activeOrders) {
      if (!_timedOrderIds.add(o.id)) continue;
      unawaited(
        DeliveryTimingStore.recordAccepted({
          o.id,
          o.orderCode,
        }, acceptedAt: o.acceptedAt),
      );
    }
  }

  void _syncTracking(List<DeliveryOrder> activeOrders) {
    final socket = ref.read(socketServiceProvider);
    final ids = activeOrders.map((o) => o.id).toSet();
    for (final id in ids.difference(_trackedOrderIds)) {
      socket.joinTracking(id);
    }
    for (final id in _trackedOrderIds.difference(ids)) {
      socket.leaveTracking(id);
    }
    _trackedOrderIds = ids;
  }

  String? _selectionFor(List<DeliveryOrder> orders, String? preferredId) {
    if (orders.isEmpty) return null;
    final current = _loaded?.currentOrder?.id;
    if (current != null && orders.any((o) => o.id == current)) return current;
    if (preferredId != null && orders.any((o) => o.id == preferredId)) {
      return preferredId;
    }
    return orders.first.id;
  }

  /// `GET /orders/current` and `GET /orders/available` don't project
  /// `deliveryVerification`, so a routine refresh always reports OTP as
  /// not-required.
  DeliveryOrder _preserveOtpState(
    DeliveryOrder? previous,
    DeliveryOrder fresh,
  ) {
    if (previous == null || previous.id != fresh.id) return fresh;
    if (previous.dropOtpRequired && !fresh.dropOtpRequired) {
      return fresh.copyWith(
        dropOtpRequired: true,
        dropOtpVerified: previous.dropOtpVerified,
      );
    }
    return fresh;
  }

  Future<DeliveryOrder> _hydrateOtpState(
    DeliveryOrder? previous,
    DeliveryOrder fresh,
  ) async {
    if (previous != null && previous.id == fresh.id) {
      return _preserveOtpState(previous, fresh);
    }
    if (fresh.currentPhase == 'at_drop') {
      final detailsResult = await _repository.getOrderDetails(fresh.id);
      return detailsResult.when(success: (full) => full, failure: (_) => fresh);
    }
    return fresh;
  }

  Future<List<DeliveryOrder>> _hydrateAll(List<DeliveryOrder> fresh) {
    final previous = _loaded;
    return Future.wait(
      fresh.map((o) => _hydrateOtpState(previous?.activeOrderById(o.id), o)),
    );
  }

  void startPolling() {
    _pollTimer?.cancel();
    refreshAll();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_inBackground) return;
      refreshAll();
    });
    _lifecycle ??= AppLifecycleListener(
      // Catch up at once when the rider comes back.
      onResume: () {
        if (_pollTimer != null) refreshAll();
      },
    );
  }

  AppLifecycleListener? _lifecycle;

  static bool get _inBackground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Focus a different active delivery (multi-order switcher).
  void selectOrder(String orderId) {
    final current = _loaded;
    if (current == null || current.activeOrderById(orderId) == null) return;
    _setLoaded(current.copyWith(selectedOrderId: () => orderId));
  }

  Future<void> refreshAll() => _allRunner.run();

  Future<void> _doRefreshAll() async {
    if (state is OrdersInitial) state = const OrdersLoading();
    for (var attempt = 0; attempt < 3; attempt++) {
      final version = _mutationVersion;
      final tripTicket = ++_tripTicket;
      final tripResult = await _repository.getCurrentTrip();
      final CurrentTrip? trip = tripResult.when(
        success: (t) => t,
        failure: (_) => null,
      );

      // Couldn't reach /current: keep the deliveries we already know about
      // instead of wiping them on a transient network error.
      if (trip == null && (_loaded?.hasActiveOrder ?? false)) return;

      if (trip != null && trip.activeOrders.isNotEmpty) {
        final hydrated = await _hydrateAll(trip.activeOrders);
        if (version != _mutationVersion) continue;
        // A newer /orders/current answer already landed.
        if (tripTicket < _tripApplied) return;
        _tripApplied = tripTicket;
        _setLoaded(
          OrdersLoaded(
            availableOrders: _loaded?.availableOrders ?? const [],
            activeOrders: hydrated,
            selectedOrderId: _selectionFor(hydrated, trip.activeOrder?.id),
            orderLimit: trip.orderLimit,
            canAcceptMore: trip.canAcceptMore,
          ),
        );
        return;
      }

      final availableTicket = ++_availableTicket;
      final availableResult = await _repository.getAvailableOrders();
      if (version != _mutationVersion) continue;
      if (trip != null && tripTicket < _tripApplied) return;
      availableResult.when(
        success: (orders) {
          final prev = _loaded;
          // /orders/current failed and another refresh has since found an
          // active order: an offers-only snapshot must not wipe it.
          if (trip == null && (prev?.hasActiveOrder ?? false)) return;
          if (trip != null) _tripApplied = tripTicket;
          final freshList = availableTicket >= _availableApplied;
          if (freshList) _availableApplied = availableTicket;
          _setLoaded(
            OrdersLoaded(
              availableOrders: freshList
                  ? orders
                  : (prev?.availableOrders ?? orders),
              orderLimit: trip != null ? trip.orderLimit : prev?.orderLimit,
              canAcceptMore: trip != null
                  ? trip.canAcceptMore
                  : prev?.canAcceptMore,
            ),
          );
        },
        failure: (error) {
          if (state is! OrdersLoaded) state = OrdersError(error.message);
        },
      );
      return;
    }
  }

  Future<void> refreshAvailable() => _availableRunner.run();

  Future<void> _doRefreshAvailable() async {
    if (_loaded?.hasActiveOrder ?? false) return;
    final version = _mutationVersion;
    final ticket = ++_availableTicket;
    final result = await _repository.getAvailableOrders();
    if (version != _mutationVersion) return;
    if (ticket < _availableApplied) return;
    final now = _loaded;
    if (now?.hasActiveOrder ?? false) return;
    result.when(
      success: (orders) {
        _availableApplied = ticket;
        _setLoaded(
          OrdersLoaded(
            availableOrders: orders,
            orderLimit: now?.orderLimit,
            canAcceptMore: now?.canAcceptMore,
          ),
        );
      },
      failure: (_) {},
    );
  }

  Future<void> refreshCurrent() => _currentRunner.run();

  Future<void> _doRefreshCurrent() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final version = _mutationVersion;
      final ticket = ++_tripTicket;
      final result = await _repository.getCurrentTrip();
      final CurrentTrip? trip = result.when(
        success: (t) => t,
        failure: (_) => null,
      );
      if (trip == null) return;
      final hydrated = await _hydrateAll(trip.activeOrders);
      if (version != _mutationVersion) continue;
      if (ticket < _tripApplied) return;
      _tripApplied = ticket;
      _setLoaded(
        OrdersLoaded(
          availableOrders: _loaded?.availableOrders ?? const [],
          activeOrders: hydrated,
          selectedOrderId: _selectionFor(hydrated, trip.activeOrder?.id),
          orderLimit: trip.orderLimit,
          canAcceptMore: trip.canAcceptMore,
        ),
      );
      return;
    }
  }

  /// [orderId] plus the other id (Mongo `_id` / order code) of the same order
  /// when it is in the current lists.
  Set<String> _idsOf(String orderId) {
    final ids = <String>{orderId};
    final now = _loaded;
    if (now == null) return ids;
    for (final o in [...now.availableOrders, ...now.activeOrders]) {
      if (o.id == orderId || o.orderCode == orderId) {
        ids
          ..add(o.id)
          ..add(o.orderCode);
      }
    }
    ids.removeWhere((id) => id.isEmpty);
    return ids;
  }

  /// Whether [o] is the order named by [orderId] (Mongo `_id` or order code).
  static bool _isOrder(DeliveryOrder o, String orderId) =>
      o.id == orderId || (o.orderCode.isNotEmpty && o.orderCode == orderId);

  static bool _isNotReadyYet(Result<DeliveryOrder, AppError> result) =>
      result.maybeWhen(
        failure: (e) => e.message.toLowerCase().contains('not ready'),
        orElse: () => false,
      );

  Future<Result<DeliveryOrder, AppError>> acceptOrder(String orderId) async {
    var result = await _repository.accept(orderId);
    for (var attempt = 0; attempt < 7 && _isNotReadyYet(result); attempt++) {
      await Future<void>.delayed(const Duration(seconds: 3));
      result = await _repository.accept(orderId);
    }
    result.when(
      success: (order) {
        // Taken after all (e.g. accepted from the overlay after a decline).
        unawaited(
          RejectedOffersStore.remove({orderId, order.id, order.orderCode}),
        );
        // Start the clock for "Delivered in X mins".
        unawaited(
          DeliveryTimingStore.recordAccepted({
            orderId,
            order.id,
            order.orderCode,
          }, acceptedAt: order.acceptedAt),
        );
        _mutationVersion++;
        final prev = _loaded;
        final existing = prev?.activeOrders ?? const <DeliveryOrder>[];
        // One entry per order, however the caller named it.
        final updated = <DeliveryOrder>[
          order,
          ...existing.where((o) => o.id != order.id && !_isOrder(o, orderId)),
        ];
        final limit = prev?.orderLimit;
        _setLoaded(
          OrdersLoaded(
            availableOrders: (prev?.availableOrders ?? const <DeliveryOrder>[])
                .where((o) => o.id != order.id && !_isOrder(o, orderId))
                .toList(),
            activeOrders: updated,
            selectedOrderId: prev?.currentOrder?.id ?? order.id,
            orderLimit: limit,
            canAcceptMore: limit != null
                ? updated.length < limit
                : prev?.canAcceptMore,
          ),
        );
        // Pick up the server's view of the list and capacity.
        unawaited(refreshCurrent());
      },
      failure: (_) {},
    );
    return result;
  }

  /// Declines an offer, or — for an order the rider already holds — cancels
  /// that accepted delivery (pass the rider's [reason]).
  Future<Result<DeliveryOrder, AppError>> rejectOrder(
    String orderId, {
    String? reason,
  }) async {
    final wasActive =
        _loaded?.activeOrders.any((o) => _isOrder(o, orderId)) ?? false;
    final rejectedIds = _idsOf(orderId);
    if (!wasActive) await RejectedOffersStore.add(rejectedIds);
    final result = await _repository.reject(orderId, reason: reason);
    result.when(
      success: (_) {
        if (!wasActive) {
          refreshAvailable();
          return;
        }
        // A cancelled delivery goes back to dispatch; don't offer it to the
        // rider who just gave it up.
        unawaited(RejectedOffersStore.add(rejectedIds));
        _mutationVersion++;
        final now = _loaded;
        final remaining = (now?.activeOrders ?? const <DeliveryOrder>[])
            .where((o) => !_isOrder(o, orderId))
            .toList();
        final focused = now?.currentOrder?.id;
        final limit = now?.orderLimit;
        // Leaving the cancelled order's tracking room happens in _setLoaded.
        _setLoaded(
          OrdersLoaded(
            availableOrders: remaining.isEmpty
                ? const []
                : (now?.availableOrders ?? const []),
            activeOrders: remaining,
            selectedOrderId: remaining.isEmpty
                ? null
                : (focused != null && remaining.any((o) => o.id == focused)
                      ? focused
                      : remaining.first.id),
            orderLimit: limit,
            canAcceptMore: limit != null
                ? remaining.length < limit
                : now?.canAcceptMore,
          ),
        );
        // Re-read /orders/current (and offers, if nothing is left).
        unawaited(refreshAll());
      },
      failure: (_) {},
    );
    return result;
  }

  Future<Result<DeliveryOrder, AppError>> reachedPickup(String orderId) =>
      _mutateOrder(orderId, () => _repository.reachedPickup(orderId));

  Future<Result<DeliveryOrder, AppError>> confirmPickup(
    String orderId, {
    String? billImageUrl,
  }) => _mutateOrder(
    orderId,
    () => _repository.confirmPickup(orderId, billImageUrl: billImageUrl),
  );

  Future<Result<DeliveryOrder, AppError>> reachedDrop(String orderId) =>
      _mutateOrder(orderId, () => _repository.reachedDrop(orderId));

  Future<Result<DeliveryOrder, AppError>> verifyDropOtp(
    String orderId,
    String otp,
  ) => _mutateOrder(orderId, () => _repository.verifyDropOtp(orderId, otp));

  /// "Delivered in 15 mins" for the last order this rider completed, or null
  /// when the start time is unknown.
  String? lastDeliveredLabel;

  Future<Result<DeliveryOrder, AppError>> completeOrder(String orderId) async {
    final before = _loaded?.activeOrders
        .where((o) => o.id == orderId || o.orderCode == orderId)
        .firstOrNull;
    final result = await _repository.complete(orderId);
    lastDeliveredLabel = null;
    if (result.maybeWhen(success: (_) => true, orElse: () => false)) {
      final mins = await DeliveryTimingStore.minutesFor({
        orderId,
        before?.id,
        before?.orderCode,
      }, serverAcceptedAt: before?.acceptedAt);
      lastDeliveredLabel = mins == null
          ? null
          : DeliveryTimingStore.label(mins);
    }
    result.when(
      success: (_) {
        _mutationVersion++;
        final now = _loaded;
        final remaining = (now?.activeOrders ?? const <DeliveryOrder>[])
            .where((o) => !_isOrder(o, orderId))
            .toList();
        final focused = now?.currentOrder?.id;
        final limit = now?.orderLimit;
        // Leaving the delivered order's tracking room happens in _setLoaded.
        _setLoaded(
          OrdersLoaded(
            availableOrders: remaining.isEmpty
                ? const []
                : (now?.availableOrders ?? const []),
            activeOrders: remaining,
            // Move on to the next delivery the rider still holds, if any.
            selectedOrderId: remaining.isEmpty
                ? null
                : (focused != null && remaining.any((o) => o.id == focused)
                      ? focused
                      : remaining.first.id),
            orderLimit: limit,
            canAcceptMore: limit != null
                ? remaining.length < limit
                : now?.canAcceptMore,
          ),
        );
        unawaited(refreshAll());
        // The customer-rating prompt is not shown: the backend has no endpoint
        // for a rider to rate the customer.
      },
      failure: (_) {},
    );
    return result;
  }

  /// Applies a status-change response to the order it belongs to — never to
  /// whichever order happens to be focused — then re-reads the list.
  Future<Result<DeliveryOrder, AppError>> _mutateOrder(
    String orderId,
    Future<Result<DeliveryOrder, AppError>> Function() action,
  ) async {
    final result = await action();
    result.when(
      success: (order) {
        _mutationVersion++;
        final prev = _loaded;
        final existing = prev?.activeOrders ?? const <DeliveryOrder>[];
        // Matched by either id so a caller passing the order code can't add the
        // same delivery twice.
        bool same(DeliveryOrder o) => _isOrder(o, orderId) || o.id == order.id;
        final found = existing.any(same);
        final updated = found
            ? [for (final o in existing) same(o) ? order : o]
            : [order, ...existing];
        _setLoaded(
          OrdersLoaded(
            availableOrders: prev?.availableOrders ?? const [],
            activeOrders: updated,
            selectedOrderId: prev?.currentOrder?.id ?? order.id,
            orderLimit: prev?.orderLimit,
            canAcceptMore: prev?.canAcceptMore,
          ),
        );
        unawaited(refreshCurrent());
      },
      failure: (_) {},
    );
    return result;
  }
}

final ordersControllerProvider =
    NotifierProvider<OrdersController, OrdersState>(OrdersController.new);
