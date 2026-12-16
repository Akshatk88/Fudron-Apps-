import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/offers/domain/offer_model.dart';

/// The restaurant's own coupons — `/food/restaurant/coupons` on the server
/// (web: Coupon list / Create coupon).
class OfferRepository {
  OfferRepository(this._dio);

  final Dio _dio;

  /// `GET /food/restaurant/coupons` → the coupon array itself.
  Future<List<OfferModel>> list() async {
    final response = await _dio.get('/food/restaurant/coupons');
    final body = response.data;
    final List<dynamic> list = body is List
        ? body
        : (body is Map && body['coupons'] is List
              ? body['coupons'] as List
              : const []);
    return list
        .whereType<Map>()
        .map((e) => OfferModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// `POST /food/restaurant/coupons` → the created coupon (status `Pending`).
  Future<OfferModel> create({
    required String couponCode,
    required String discountType,
    required double discountValue,
    double? minOrderValue,
    double? maxDiscount,
    int? usageLimit,
    int? perUserLimit,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await _dio.post(
      '/food/restaurant/coupons',
      data: {
        'couponCode': couponCode,
        'discountType': discountType,
        'discountValue': discountValue,
        'minOrderValue': ?minOrderValue,
        'maxDiscount': ?maxDiscount,
        'usageLimit': ?usageLimit,
        'perUserLimit': ?perUserLimit,
        'startDate': startDate.toIso8601String().split('T').first,
        'endDate': endDate.toIso8601String().split('T').first,
      },
    );
    return OfferModel.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  Future<void> delete(String id) async {
    await _dio.delete('/food/restaurant/coupons/$id');
  }
}

final offerRepositoryProvider = Provider<OfferRepository>((ref) {
  return OfferRepository(ref.watch(dioProvider));
});
