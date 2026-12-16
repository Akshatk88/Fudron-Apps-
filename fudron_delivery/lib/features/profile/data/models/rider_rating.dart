/// One customer rating of this rider, from `GET /food/delivery/ratings`.
class RiderRating {
  const RiderRating({
    required this.orderId,
    required this.rating,
    this.orderNumber,
    this.comment,
    this.customerName,
    this.restaurantName,
    this.ratedAt,
  });

  final String orderId;
  final String? orderNumber;
  final int rating;
  final String? comment;
  final String? customerName;
  final String? restaurantName;
  final DateTime? ratedAt;

  factory RiderRating.fromJson(Map<String, dynamic> json) {
    String? str(Object? v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final rawRating =
        json['rating'] ??
        (json['ratings'] is Map ? (json['ratings'] as Map)['rating'] : null);
    return RiderRating(
      orderId:
          str(json['orderMongoId'] ?? json['_id'] ?? json['orderId']) ?? '',
      orderNumber: str(json['orderNumber'] ?? json['orderId']),
      rating: (num.tryParse(rawRating?.toString() ?? '') ?? 0).round().clamp(
        0,
        5,
      ),
      comment: str(json['comment']),
      customerName: str(
        json['customerName'] ??
            (json['user'] is Map ? (json['user'] as Map)['name'] : null),
      ),
      restaurantName: str(json['restaurantName']),
      ratedAt: DateTime.tryParse(
        (json['ratedAt'] ?? json['deliveredAt'] ?? json['createdAt'] ?? '')
            .toString(),
      )?.toLocal(),
    );
  }
}

class RiderRatingsPage {
  const RiderRatingsPage({
    required this.items,
    this.average,
    this.total,
    this.breakdown = const {},
    this.totalPages = 1,
  });

  final List<RiderRating> items;
  final double? average;
  final int? total;

  /// Star (1-5) → count.
  final Map<int, int> breakdown;
  final int totalPages;

  factory RiderRatingsPage.fromJson(Map<String, dynamic> data) {
    final summary = data['summary'] is Map
        ? (data['summary'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final rawItems = data['items'] ?? data['ratings'] ?? data['data'];
    final breakdown = <int, int>{};
    if (summary['breakdown'] is Map) {
      (summary['breakdown'] as Map).forEach((k, v) {
        final star = int.tryParse(k.toString());
        final count = int.tryParse(v.toString());
        if (star != null && count != null) breakdown[star] = count;
      });
    }
    final pagination = data['pagination'] is Map
        ? (data['pagination'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return RiderRatingsPage(
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map((e) => RiderRating.fromJson(e.cast<String, dynamic>()))
                .where((r) => r.rating > 0)
                .toList()
          : const [],
      average: num.tryParse(summary['average']?.toString() ?? '')?.toDouble(),
      total: int.tryParse(summary['total']?.toString() ?? ''),
      breakdown: breakdown,
      totalPages: int.tryParse(pagination['totalPages']?.toString() ?? '') ?? 1,
    );
  }
}
