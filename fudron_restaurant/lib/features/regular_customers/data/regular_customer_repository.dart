import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/regular_customers/domain/regular_customer_model.dart';

class RegularCustomerRepository {
  RegularCustomerRepository(this._dio);

  final Dio _dio;

  /// `GET /food/restaurant/customers/regular?page&limit` — customers with 6+
  /// non-cancelled orders at this restaurant in the current calendar month.
  Future<RegularCustomersPage> list({int page = 1, int limit = 20}) async {
    final response = await _dio.get(
      '/food/restaurant/customers/regular',
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    final items = (data['data'] is List ? data['data'] as List : const [])
        .whereType<Map>()
        .map((e) => RegularCustomer.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final pagination = data['pagination'] is Map
        ? data['pagination'] as Map
        : (data['meta'] is Map ? data['meta'] as Map : const {});
    return RegularCustomersPage(
      items: items,
      page: page,
      totalPages: pagination['totalPages'] is num
          ? (pagination['totalPages'] as num).toInt()
          : 1,
    );
  }
}

final regularCustomerRepositoryProvider = Provider<RegularCustomerRepository>(
  (ref) => RegularCustomerRepository(ref.watch(dioProvider)),
);
