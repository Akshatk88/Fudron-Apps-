import '../constants/app_constants.dart';

/// Central API configuration.
class ApiConfig {
  const ApiConfig._();

  static const String host = AppConstants.hostUrl;

  static const String baseUrl = AppConstants.baseUrl;

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Resolves a possibly-relative upload path (`/uploads/...`) to an absolute
  /// URL.
  static String resolveMedia(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return path.startsWith('/') ? '$host$path' : '$host/$path';
  }
}

/// Endpoint paths, relative to [ApiConfig.baseUrl].
class ApiPaths {
  const ApiPaths._();

  // Auth
  static const String requestOtp = '/food/auth/user/request-otp';
  static const String verifyOtp = '/food/auth/user/verify-otp';
  static const String refreshToken = '/food/auth/refresh-token';
  static const String logout = '/food/auth/logout';
  static const String me = '/food/auth/me';

  // User
  static const String profile = '/food/user/profile';
  static const String profileImage = '/food/user/profile/profile-image';
  static const String addresses = '/food/user/addresses';
  static const String cart = '/food/user/cart';
  static const String wallet = '/food/user/wallet';
  static const String payLater = '/food/user/pay-later';
  static const String payLaterRepayWallet = '/food/user/pay-later/repay/wallet';
  static const String payLaterRepayRazorpayStart =
      '/food/user/pay-later/repay/razorpay/start';
  static const String payLaterRepayRazorpayVerify =
      '/food/user/pay-later/repay/razorpay/verify';
  static const String cashbackHistory = '/food/user/cashback';
  static const String refundHistory = '/food/user/refunds';
  static const String cashbackSettings = '/food/admin/cashback-settings/public';
  static const String referralStats = '/food/user/referrals/stats';
  static const String referralDetails = '/food/user/referrals/details';
  static const String favorites = '/food/user/favorites';
  static const String favoriteRestaurants = '/food/user/favorites/restaurants';
  static const String favoriteFoods = '/food/user/favorites/foods';

  /// Screen-view / app-event ingestion.
  static const String activityEvents = '/food/user/activity-events';

  // Discovery
  static const String restaurants = '/food/restaurant/restaurants';
  static const String publicFoods = '/food/restaurant/public/foods';
  static const String categories = '/food/restaurant/categories/public';
  static const String offers = '/food/restaurant/offers';
  static const String searchUnified = '/food/search/unified';

  static String restaurantById(String id) => '$restaurants/$id';
  static String restaurantMenu(String id) => '$restaurants/$id/menu';
  static String restaurantAddons(String id) => '$restaurants/$id/addons';
  static String restaurantTimings(String id) =>
      '$restaurants/$id/outlet-timings';
  static String restaurantReviews(String id) => '$restaurants/$id/reviews';

  // Home / landing
  static const String heroBanners = '/food/hero-banners/public';

  /// Admin-managed promotional banners for the home carousel.
  static const String promoBanners = '/food/hero-banners/public';
  static const String under99Restaurants =
      '/food/restaurant/restaurants/under-99';
  static const String exploreIcons = '/food/explore-icons/public';
  static const String landingSettings = '/food/landing/settings/public';

  /// Restaurant ad banners (no auth, optional `?zoneId=`).
  static const String advertisements = '/food/advertisements/public';

  /// `{ event: "impression" | "click" }` (no auth) — fire-and-forget counter.
  static String advertisementTrack(String id) =>
      '/food/advertisements/${Uri.encodeComponent(id)}/track';

  // Zones
  static const String zoneDetect = '/food/zones/detect';

  // Orders
  static const String orders = '/food/orders';
  static const String orderCalculate = '/food/orders/calculate';
  static const String verifyPayment = '/food/orders/verify-payment';
  static String orderById(String id) => '$orders/$id';

  /// Order chat history (user + restaurant + driver share one thread).
  static String orderChat(String id) =>
      '$orders/${Uri.encodeComponent(id)}/chat';

  // Notifications / FCM
  static const String notificationInbox = '/food/notifications/inbox';
  static const String fcmSaveMobile = '/fcm-tokens/mobile/save';
  static const String fcmRemove = '/fcm-tokens/remove';

  // CMS / settings
  static const String businessSettings = '/food/admin/business-settings/public';
  // `/food/admin/*-settings/public` other than business settings are behind
  // admin auth; the customer fee settings live here.
  static const String feeSettings = '/food/fee-settings/public';
  static String cmsPage(String key) => '/food/pages/$key';

  /// Public website content: `faqs`, `statsHighlights`.
  static const String marketingPage = '/food/marketing-landing-page/public';

  /// `{ referralSettings: { user: { referrerReward, refereeReward } } }`.
  static const String referralSettings = '/food/referral-settings';
}
