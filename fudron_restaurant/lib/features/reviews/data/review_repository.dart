import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/reviews/domain/review_model.dart';

/// Customer reviews.
class ReviewRepository {
  ReviewRepository(this._dio);

  final Dio _dio;

  static const _pageSize = 500;
  static const _maxPages = 4;

  Future<ReviewsPage> list() async {
    final reviews = <ReviewModel>[];
    for (var page = 1; page <= _maxPages; page++) {
      final response = await _dio.get(
        '/food/restaurant/orders',
        queryParameters: {'page': page, 'limit': _pageSize},
      );
      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      final orders = (data['data'] is List ? data['data'] as List : const [])
          .whereType<Map>();
      for (final order in orders) {
        final review = ReviewModel.fromOrder(Map<String, dynamic>.from(order));
        if (review != null) reviews.add(review);
      }
      final meta = data['meta'] is Map ? data['meta'] as Map : const {};
      final totalPages = meta['totalPages'] is num
          ? (meta['totalPages'] as num).toInt()
          : 1;
      if (page >= totalPages) break;
    }

    final rated = reviews.where((r) => r.rating > 0).toList();
    final average = rated.isEmpty
        ? 0.0
        : rated.fold<int>(0, (sum, r) => sum + r.rating) / rated.length;
    return ReviewsPage(
      reviews: reviews,
      // No reply feature on the server.
      canReply: false,
      rating: (average * 10).roundToDouble() / 10,
      totalRatings: rated.length,
    );
  }

  /// The server cannot store replies to reviews; the Reply button is hidden
  /// ([ReviewsPage.canReply] is always false).
  Future<(String, DateTime?)> reply(String id, String text) async {
    throw ApiException('Replying to reviews is not available.');
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(dioProvider));
});
