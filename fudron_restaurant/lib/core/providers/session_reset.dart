import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/services/socket_service.dart';
import 'package:food_user_application/features/addons/presentation/controllers/addon_controller.dart';
import 'package:food_user_application/features/complaints/presentation/controllers/complaint_controller.dart';
import 'package:food_user_application/features/finance/presentation/controllers/finance_controller.dart';
import 'package:food_user_application/features/menu_categories/presentation/controllers/category_controller.dart';
import 'package:food_user_application/features/menu_items/presentation/controllers/menu_controller.dart';
import 'package:food_user_application/features/offers/presentation/controllers/offer_controller.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/controllers/order_history_controller.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';
import 'package:food_user_application/features/reviews/presentation/controllers/reviews_controller.dart';
import 'package:food_user_application/features/support/presentation/controllers/support_controller.dart';
import 'package:food_user_application/features/zones/data/zone_repository.dart';

/// Every provider listed here caches data scoped to *one logged-in restaurant*.
void resetSessionScopedProviders(Ref ref) {
  ref.invalidate(restaurantProfileControllerProvider);
  ref.invalidate(categoryControllerProvider);
  ref.invalidate(menuControllerProvider);
  ref.invalidate(addonControllerProvider);
  ref.invalidate(offerControllerProvider);
  ref.invalidate(complaintControllerProvider);
  ref.invalidate(reviewsControllerProvider);
  ref.invalidate(supportControllerProvider);
  ref.invalidate(financeControllerProvider);
  ref.invalidate(withdrawalsControllerProvider);
  ref.invalidate(liveOrdersControllerProvider);
  ref.invalidate(socketServiceProvider);
  ref.invalidate(orderHistoryControllerProvider);
  ref.invalidate(activeZonesProvider);
}
