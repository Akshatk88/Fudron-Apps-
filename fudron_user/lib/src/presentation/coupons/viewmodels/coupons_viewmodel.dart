import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/catalog_providers.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';

/// A coupon from `GET /food/restaurant/offers`.
class CouponModel {
  final String id;
  final String code;
  final String discountText;
  final String description;
  final double minSpend;
  final String expiryDate;

  const CouponModel({
    required this.id,
    required this.code,
    required this.discountText,
    required this.description,
    required this.minSpend,
    required this.expiryDate,
  });

  factory CouponModel.fromApi(Map<String, dynamic> json) {
    final end = json['endDate']?.toString();
    return CouponModel(
      id: (json['id'] ?? json['offerId'] ?? '').toString(),
      code: (json['couponCode'] ?? '').toString(),
      discountText: (json['title'] ?? '').toString(),
      description: (json['restaurantName'] ?? '').toString(),
      minSpend: (json['minOrderValue'] as num?)?.toDouble() ?? 0.0,
      expiryDate: end == null ? '' : end.split('T').first,
    );
  }
}

/// Live coupon list.
final couponsProvider = FutureProvider<List<CouponModel>>((ref) async {
  try {
    final cart = ref.watch(
      cartViewModelProvider.select(
        (s) => (
          restaurantId: s.items.isEmpty
              ? null
              : s.items.first.food.restaurantId,
          subtotal: s.items.fold<double>(0, (sum, i) => sum + i.totalPrice),
        ),
      ),
    );
    final offers = await ref
        .watch(catalogRemoteDataSourceProvider)
        .getOffers(
          restaurantId: (cart.restaurantId?.isEmpty ?? true)
              ? null
              : cart.restaurantId,
          subtotal: cart.subtotal > 0 ? cart.subtotal : null,
        );
    return offers
        .where((o) => o['showInCart'] != false)
        .map(CouponModel.fromApi)
        .toList();
  } catch (_) {
    return const [];
  }
});

/// Sync view for widgets that just need the current list (empty until loaded).
final couponsViewModelProvider = Provider<List<CouponModel>>((ref) {
  return ref.watch(couponsProvider).value ?? const [];
});
