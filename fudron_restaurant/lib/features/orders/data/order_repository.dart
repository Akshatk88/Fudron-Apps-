import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/orders/domain/order_invoice.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';

class OrderListPage {
  OrderListPage({
    required this.orders,
    required this.total,
    required this.totalPages,
  });
  final List<OrderModel> orders;
  final int total;
  final int totalPages;
}

class OrderRepository {
  OrderRepository(this._dio);

  final Dio _dio;

  Future<OrderListPage> list({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final response = await _dio.get(
      '/food/restaurant/orders',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final list = data['data'] is List ? data['data'] as List : const [];
    final meta = data['meta'] is Map
        ? Map<String, dynamic>.from(data['meta'] as Map)
        : const <String, dynamic>{};
    var orders = list
        .whereType<Map>()
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final term = (search ?? '').trim().toLowerCase();
    if (term.isNotEmpty) {
      orders = orders
          .where(
            (o) =>
                o.displayId.toLowerCase().contains(term) ||
                o.formattedDisplayId.toLowerCase().contains(term) ||
                o.customerName.toLowerCase().contains(term) ||
                o.customerPhone.contains(term),
          )
          .toList();
    }
    return OrderListPage(
      orders: orders,
      total: (meta['total'] is num)
          ? (meta['total'] as num).toInt()
          : list.length,
      totalPages: (meta['totalPages'] is num)
          ? (meta['totalPages'] as num).toInt()
          : 1,
    );
  }

  /// Live/current orders view — a generous single page covering everything the
  /// Orders screen buckets into its 7 tabs (client-side, see
  /// [OrderModel.restaurantBucket]).
  Future<List<OrderModel>> listCurrent({int limit = 100}) async {
    final page = await list(page: 1, limit: limit);
    return page.orders;
  }

  /// `GET /food/restaurant/orders/:orderId` → `{ order, earningBreakdown }`.
  Future<OrderModel> getById(String orderId) async {
    final data = await _getDetail(orderId);
    return _orderFromDetail(data);
  }

  Future<Map<String, dynamic>> _getDetail(String orderId) async {
    final response = await _dio.get('/food/restaurant/orders/$orderId');
    return Map<String, dynamic>.from(response.data as Map);
  }

  OrderModel _orderFromDetail(Map<String, dynamic> data) {
    final order = OrderModel.fromJson(
      Map<String, dynamic>.from(data['order'] as Map),
    );
    final current = order.finance;
    if (current != null && !current.isPricingEstimate) return order;
    final finance = OrderFinanceModel.fromEarningBreakdown(
      data['earningBreakdown'],
      order.pricing,
    );
    return finance == null ? order : order.copyWith(finance: finance);
  }

  /// The bill ("Print bill").
  Future<OrderInvoice> getInvoice(String orderId) async {
    final data = await _getDetail(orderId);
    final order = _orderFromDetail(data);
    Map<String, dynamic> restaurant = const {};
    try {
      final response = await _dio.get('/food/restaurant/current');
      final current = Map<String, dynamic>.from(response.data as Map);
      if (current['restaurant'] is Map) {
        restaurant = Map<String, dynamic>.from(current['restaurant'] as Map);
      }
    } catch (_) {
      // The bill still prints without the outlet header details.
    }
    final rawOrder = Map<String, dynamic>.from(data['order'] as Map);
    return OrderInvoice.fromOrder(
      order,
      rawOrder: rawOrder,
      restaurant: restaurant,
    );
  }

  /// `PATCH /food/restaurant/orders/:orderId/status` with `{ orderStatus,
  /// reason? }`.
  Future<OrderModel> updateStatus(
    String orderId,
    String orderStatus, {
    String? note,
  }) async {
    final response = await _dio.patch(
      '/food/restaurant/orders/$orderId/status',
      data: {
        'orderStatus': orderStatus,
        if (note != null && note.isNotEmpty) 'reason': note,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return OrderModel.fromJson(Map<String, dynamic>.from(data['order'] as Map));
  }

  Future<void> resendNotification(String orderId) async {
    await _dio.post('/food/restaurant/orders/$orderId/resend-notification');
  }

  /// The server has no takeaway orders (orders are never `takeaway`, so the
  /// handover button never shows) and no handover route.
  Future<OrderModel> handOverTakeaway(String orderId, String code) async {
    throw ApiException('Takeaway handover is not available.');
  }
}

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(ref.watch(dioProvider));
});
