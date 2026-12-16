/// One customer review from `GET /restaurants/:id/reviews`.
class RestaurantReview {
  final String id;
  final String userName;
  final double rating;
  final String comment;
  final DateTime? ratedAt;

  const RestaurantReview({
    required this.id,
    required this.userName,
    required this.rating,
    required this.comment,
    this.ratedAt,
  });

  factory RestaurantReview.fromJson(Map<String, dynamic> json) {
    final name = (json['userName'] ?? '').toString().trim();
    return RestaurantReview(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      userName: name.isEmpty ? 'Fudron user' : name,
      rating: _num(json['rating']),
      comment: (json['comment'] ?? '').toString().trim(),
      ratedAt: DateTime.tryParse((json['ratedAt'] ?? '').toString()),
    );
  }
}

/// One page of reviews plus the restaurant summary and 5..1 star breakdown.
class RestaurantReviewsPage {
  final String restaurantName;
  final double rating;
  final int totalRatings;

  /// Count of reviews per star, keys 1..5.
  final Map<int, int> breakdown;
  final List<RestaurantReview> reviews;
  final int page;
  final int totalPages;

  /// Number of rated reviews: the "N ratings" figure and the denominator of the
  /// breakdown bars.
  final int total;

  const RestaurantReviewsPage({
    required this.restaurantName,
    required this.rating,
    required this.totalRatings,
    required this.breakdown,
    required this.reviews,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  bool get hasMore => page < totalPages;

  factory RestaurantReviewsPage.fromJson(Map<String, dynamic> json) {
    final r = json['restaurant'] is Map
        ? Map<String, dynamic>.from(json['restaurant'] as Map)
        : const <String, dynamic>{};
    final b = json['breakdown'] is Map ? json['breakdown'] as Map : const {};
    final p = json['pagination'] is Map ? json['pagination'] as Map : const {};
    final list = json['reviews'] is List ? json['reviews'] as List : const [];
    return RestaurantReviewsPage(
      restaurantName: (r['restaurantName'] ?? '').toString(),
      rating: _num(r['rating']),
      totalRatings: _num(r['totalRatings']).toInt(),
      breakdown: {
        for (var star = 1; star <= 5; star++) star: _num(b['$star']).toInt(),
      },
      reviews: [
        for (final e in list)
          if (e is Map) RestaurantReview.fromJson(Map<String, dynamic>.from(e)),
      ],
      page: _num(p['page']).toInt().clamp(1, 1 << 30),
      totalPages: _num(p['totalPages']).toInt(),
      total: _num(p['total']).toInt(),
    );
  }
}

double _num(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? 0;
}
