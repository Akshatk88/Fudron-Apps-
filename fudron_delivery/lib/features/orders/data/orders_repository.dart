import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../application/rejected_offers_store.dart';
import 'models/collect_payment.dart';
import 'models/delivery_order.dart';

class OrdersRepository {
  OrdersRepository(this._dio);

  final Dio _dio;

  /// Orders whose cash the rider confirmed at the door.
  final Set<String> _cashCollected = <String>{};

  /// Road ETAs already fetched, keyed by rider position and destination.
  final Map<String, ({DateTime at, Map<String, dynamic> data})> _routeCache =
      {};
  final Map<String, Future<Result<Map<String, dynamic>, AppError>>>
  _routeInFlight = {};
  static const _routeTtl = Duration(seconds: 25);

  /// After a 429 the ETA is skipped for a while instead of being retried on
  /// every tick.
  DateTime? _routeBlockedUntil;
  static const _routeBackoff = Duration(seconds: 60);

  /// `GET /orders/available` → `data: { data: [...], meta, pagination }`.
  Future<Result<List<DeliveryOrder>, AppError>> getAvailableOrders({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      await RejectedOffersStore.ensureLoaded();
      final raw = await _fetchAvailableRaw(page: page, limit: limit);
      final orders = raw
          .where((o) => !RejectedOffersStore.isRejectedOffer(o))
          .map(DeliveryOrder.fromJson)
          .toList();
      return Result.success(orders);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAvailableRaw({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _dio.get(
      ApiEndpoints.ordersAvailable,
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = res.data['data'];
    final list =
        (data is Map<String, dynamic> ? data['data'] : data) as List<dynamic>?;
    return (list ?? []).whereType<Map<String, dynamic>>().toList();
  }

  /// Details of an order the rider was only *offered*.
  Future<Result<DeliveryOrder, AppError>> getOfferDetails(
    String orderId,
  ) async {
    try {
      final res = await _dio.get(ApiEndpoints.orderDetails(orderId));
      final data = res.data['data'] as Map<String, dynamic>;
      final order = data['order'] ?? data;
      return Result.success(
        DeliveryOrder.fromJson(order as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 403 || status == 404) {
        try {
          final raw = await _fetchAvailableRaw(limit: 100);
          final match = findOrderInList(raw, orderId);
          if (match != null) {
            return Result.success(DeliveryOrder.fromJson(match));
          }
        } on DioException catch (_) {
          // Fall through to the original error.
        }
      }
      return Result.failure(_mapError(e));
    }
  }

  /// The entry of a raw order list whose Mongo `_id` / `orderMongoId` or order
  /// code (`orderId` / `order_id`) equals [orderId].
  static Map<String, dynamic>? findOrderInList(
    List<Map<String, dynamic>> orders,
    String orderId,
  ) {
    final id = orderId.trim();
    if (id.isEmpty) return null;
    final code = id.startsWith('#') ? id.substring(1) : id;
    for (final o in orders) {
      for (final key in const ['_id', 'orderMongoId', 'orderId', 'order_id']) {
        final value = o[key]?.toString().trim();
        if (value != null &&
            value.isNotEmpty &&
            (value == id || value == code)) {
          return o;
        }
      }
    }
    return null;
  }

  /// `GET /orders/current` → `data: { activeOrder }`.
  Future<Result<CurrentTrip, AppError>> getCurrentTrip() async {
    try {
      final res = await _dio.get(ApiEndpoints.ordersCurrent);
      final data = res.data['data'] as Map<String, dynamic>?;
      final rawActive = data?['activeOrder'];
      final activeOrder = rawActive is Map<String, dynamic>
          ? DeliveryOrder.fromJson(rawActive)
          : null;

      final rawList = data?['activeOrders'];
      final List<DeliveryOrder> activeOrders;
      if (rawList is List) {
        activeOrders = rawList
            .whereType<Map<String, dynamic>>()
            .map(DeliveryOrder.fromJson)
            .toList();
        if (activeOrder != null &&
            !activeOrders.any((o) => o.id == activeOrder.id)) {
          activeOrders.insert(0, activeOrder);
        }
      } else {
        activeOrders = activeOrder != null ? [activeOrder] : <DeliveryOrder>[];
      }

      final canAcceptMore = data?['canAcceptMore'];
      return Result.success(
        CurrentTrip(
          activeOrder: activeOrder,
          activeOrders: activeOrders,
          orderLimit: (data?['orderLimit'] as num?)?.toInt(),
          canAcceptMore: canAcceptMore is bool ? canAcceptMore : null,
        ),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  Future<Result<DeliveryOrder, AppError>> getOrderDetails(
    String orderId,
  ) async {
    try {
      final res = await _dio.get(ApiEndpoints.orderDetails(orderId));
      final data = res.data['data'] as Map<String, dynamic>;
      final order = data['order'] ?? data;
      return Result.success(
        DeliveryOrder.fromJson(order as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  /// `PATCH /orders/:id/accept` → the full (populated) trip DTO.
  Future<Result<DeliveryOrder, AppError>> accept(String orderId) =>
      _patchOrder(ApiEndpoints.orderAccept(orderId));

  /// Declines an offer, or cancels an accepted delivery.
  Future<Result<DeliveryOrder, AppError>> reject(
    String orderId, {
    String? reason,
  }) => _patchOrder(
    ApiEndpoints.orderReject(orderId),
    data: {'reason': reason ?? ''},
  );

  Future<Result<DeliveryOrder, AppError>> reachedPickup(String orderId) =>
      _stepThenFetch(
        orderId,
        () => _dio.patch(ApiEndpoints.orderReachedPickup(orderId)),
      );

  Future<Result<DeliveryOrder, AppError>> confirmPickup(
    String orderId, {
    String? billImageUrl,
  }) => _stepThenFetch(
    orderId,
    () => _dio.patch(
      ApiEndpoints.orderConfirmPickup(orderId),
      data: billImageUrl != null ? {'billImageUrl': billImageUrl} : null,
    ),
  );

  Future<Result<DeliveryOrder, AppError>> reachedDrop(String orderId) =>
      _stepThenFetch(
        orderId,
        () => _dio.patch(ApiEndpoints.orderReachedDrop(orderId)),
      );

  /// `POST /orders/:id/verify-drop-otp` with `{ otp }`.
  Future<Result<DeliveryOrder, AppError>> verifyDropOtp(
    String orderId,
    String otp,
  ) => _stepThenFetch(
    orderId,
    () =>
        _dio.post(ApiEndpoints.orderVerifyDropOtp(orderId), data: {'otp': otp}),
  );

  /// `PATCH /orders/:id/complete`.
  Future<Result<DeliveryOrder, AppError>> complete(String orderId) async {
    final cash = _cashCollected.contains(orderId);
    final result = await _patchOrder(
      ApiEndpoints.orderComplete(orderId),
      data: cash ? const {'paymentMode': 'cash'} : null,
    );
    result.when(
      success: (_) => _cashCollected.remove(orderId),
      failure: (_) {},
    );
    return result;
  }

  /// Road ETA from the rider to [destination] via `GET /common/maps/distance`.
  Future<Result<Map<String, dynamic>, AppError>> getRoute(
    String orderId, {
    required double lat,
    required double lng,
    required String target,
    GeoPoint? destination,
  }) {
    const empty = <String, dynamic>{'polyline': '', 'durationMins': null};
    if (destination == null) return Future.value(const Result.success(empty));

    final blockedUntil = _routeBlockedUntil;
    if (blockedUntil != null && DateTime.now().isBefore(blockedUntil)) {
      return Future.value(const Result.success(empty));
    }

    // ~11 m precision: GPS jitter while standing still must not defeat the
    // cache.
    final key =
        '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}>'
        '${destination.lat.toStringAsFixed(4)},${destination.lng.toStringAsFixed(4)}';

    final cached = _routeCache[key];
    if (cached != null && DateTime.now().difference(cached.at) < _routeTtl) {
      return Future.value(Result.success(cached.data));
    }

    return _routeInFlight[key] ??= _fetchRoute(
      key,
      lat,
      lng,
      destination,
    ).whenComplete(() => _routeInFlight.remove(key));
  }

  Future<Result<Map<String, dynamic>, AppError>> _fetchRoute(
    String key,
    double lat,
    double lng,
    GeoPoint destination,
  ) async {
    const empty = <String, dynamic>{'polyline': '', 'durationMins': null};
    try {
      final res = await _dio.get(
        ApiEndpoints.mapsDistance,
        queryParameters: {
          'originLat': lat,
          'originLng': lng,
          'destLat': destination.lat,
          'destLng': destination.lng,
        },
      );
      final data = res.data is Map ? res.data['data'] : null;
      if (data is! Map) return const Result.success(empty);
      final route = <String, dynamic>{
        'polyline': '',
        'durationMins': (data['durationMin'] as num?)?.toDouble(),
        'distanceKm': (data['distanceKm'] as num?)?.toDouble(),
      };
      if (_routeCache.length > 20) _routeCache.clear();
      _routeCache[key] = (at: DateTime.now(), data: route);
      return Result.success(route);
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        _routeBlockedUntil = DateTime.now().add(_routeBackoff);
      }
      // ETA is cosmetic — never fail the screen over it.
      return const Result.success(empty);
    }
  }

  /// `POST /orders/:id/collect/qr` → `{ shortUrl, imageUrl, amount, expiresAt
  /// }`.
  Future<Result<CollectQr, AppError>> createCollectQr(String orderId) async {
    try {
      final res = await _dio.post(ApiEndpoints.collectQr(orderId));
      final data = res.data['data'];
      if (data is! Map<String, dynamic>) {
        return Result.failure(
          NetworkError('Could not create the QR. Please try again.'),
        );
      }
      return Result.success(CollectQr.fromJson(data));
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  /// `GET /orders/:id/payment-status`.
  Future<Result<CollectPaymentStatus, AppError>> getPaymentStatus(
    String orderId,
  ) async {
    try {
      final res = await _dio.get(ApiEndpoints.paymentStatus(orderId));
      final data = res.data['data'];
      if (data is! Map<String, dynamic>) {
        return Result.failure(
          NetworkError('Could not read the payment status.'),
        );
      }
      return Result.success(CollectPaymentStatus.fromJson(data));
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  /// Cash taken at the door.
  Future<Result<bool, AppError>> collectCash(String orderId) async {
    _cashCollected.add(orderId);
    return const Result.success(true);
  }

  Future<Result<bool, AppError>> rateCustomer(
    String orderId, {
    required int rating,
    String? comment,
  }) async {
    return Result.failure(NetworkError('Customer rating is not available.'));
  }

  /// Runs a delivery step, then re-reads the full order.
  Future<Result<DeliveryOrder, AppError>> _stepThenFetch(
    String orderId,
    Future<Response<dynamic>> Function() step,
  ) async {
    DeliveryOrder? fallback;
    try {
      final res = await step();
      final body = res.data is Map ? res.data['data'] : null;
      final order = body is Map<String, dynamic>
          ? (body['order'] ?? body)
          : null;
      if (order is Map<String, dynamic>) {
        fallback = DeliveryOrder.fromJson(order);
      }
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
    final full = await getOrderDetails(orderId);
    return full.when(
      success: (order) => Result.success(order),
      failure: (error) =>
          fallback != null ? Result.success(fallback) : Result.failure(error),
    );
  }

  Future<Result<DeliveryOrder, AppError>> _patchOrder(
    String path, {
    Object? data,
  }) async {
    try {
      final res = await _dio.patch(path, data: data);
      final body = res.data['data'] as Map<String, dynamic>;
      final order = body['order'] ?? body;
      return Result.success(
        DeliveryOrder.fromJson(order as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  AppError _mapError(DioException e) {
    final responseData = e.response?.data;
    if (responseData is Map<String, dynamic>) {
      final message =
          responseData['message'] as String? ??
          responseData['error'] as String?;
      if (message != null && message.trim().isNotEmpty) {
        return NetworkError(message);
      }
    }
    if (e.response?.statusCode == 404) {
      return NetworkError('Not found');
    }
    return NetworkError('Something went wrong. Please try again.');
  }
}

/// Parsed `GET /orders/current` response.
class CurrentTrip {
  const CurrentTrip({
    required this.activeOrder,
    required this.activeOrders,
    this.orderLimit,
    this.canAcceptMore,
  });

  /// Most recent active delivery (legacy single-order field).
  final DeliveryOrder? activeOrder;

  /// Every delivery the rider currently holds, most recently updated first.
  final List<DeliveryOrder> activeOrders;

  /// Admin's live "Maximum assigned order limit"; null on older backends.
  final int? orderLimit;

  /// Whether the rider may take another order; null on older backends.
  final bool? canAcceptMore;
}

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(ref.read(dioProvider));
});
