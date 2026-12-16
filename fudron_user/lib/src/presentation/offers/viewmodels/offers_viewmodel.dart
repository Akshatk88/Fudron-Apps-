import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/catalog_providers.dart';

/// One offer from `GET /food/restaurant/offers`, as shown on the Offers screen.
class OfferItem {
  const OfferItem({
    required this.id,
    required this.code,
    required this.title,
    required this.restaurantName,
    required this.minOrder,
    required this.maxDiscount,
    required this.firstOrderOnly,
    required this.validTill,
  });

  final String id;
  final String code;
  final String title;

  /// "All Restaurants" for an offer that applies everywhere.
  final String restaurantName;

  /// 0 when there is no minimum.
  final double minOrder;

  /// Cap on a percentage discount; null when uncapped or not applicable.
  final double? maxDiscount;
  final bool firstOrderOnly;
  final DateTime? validTill;

  factory OfferItem.fromApi(Map<String, dynamic> json) {
    return OfferItem(
      id: (json['id'] ?? json['offerId'] ?? '').toString(),
      code: (json['couponCode'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      restaurantName: (json['restaurantName'] ?? '').toString(),
      minOrder: (json['minOrderValue'] as num?)?.toDouble() ?? 0,
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble(),
      firstOrderOnly: json['isFirstOrderOnly'] == true,
      validTill: DateTime.tryParse(
        (json['endDate'] ?? '').toString(),
      )?.toLocal(),
    );
  }
}

/// The live offers list.
final offersProvider = FutureProvider.autoDispose<List<OfferItem>>((ref) async {
  final raw = await ref.watch(catalogRemoteDataSourceProvider).getOffers();
  return [
    for (final o in raw.map(OfferItem.fromApi))
      // A coupon with no code or no title has nothing to show or copy.
      if (o.code.isNotEmpty && o.title.isNotEmpty) o,
  ];
});
