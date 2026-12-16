/// Central catalog of backend API paths (relative to [AppConstants.baseUrl]).
class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String requestOtp = '/food/auth/delivery/request-otp';
  static const String verifyOtp = '/food/auth/delivery/verify-otp';

  /// Not served by the backend (404).
  static const String firebaseLogin = '/food/auth/delivery/firebase-login';
  static const String refreshToken = '/food/auth/refresh-token';
  static const String logout = '/food/auth/logout';
  static const String me = '/food/auth/me';

  // Registration & profile
  static const String register = '/food/delivery/register';
  static const String signupVehicles = '/food/delivery/signup/vehicles';

  // Sign-up zone (required) and its optional service areas; both public.
  static const String zonesPublic = '/food/zones/public';
  static String serviceAreasPublic(String zoneId) =>
      '/food/zones/$zoneId/service-areas/public';
  static const String validateDocumentsPublic =
      '/food/delivery/validate-documents-public';
  static const String profile = '/food/delivery/profile';
  static const String profileDetails = '/food/delivery/profile/details';
  static const String profilePhotoBase64 =
      '/food/delivery/profile/photo-base64';
  static const String profileBankDetails =
      '/food/delivery/profile/bank-details';

  /// Soft-deletes the partner account (`DELETE /food/delivery/profile`).
  static const String deleteAccount = '/food/delivery/profile';
  static const String reverify = '/food/delivery/reverify';

  // Public global settings (no auth needed).
  static const String businessSettings = '/common/settings/public';

  // Onboarding fee (public; sign-up pays it when the admin charges one).
  static const String onboardingFeesPublic = '/common/onboarding-fees/public';
  static const String onboardingFeeCreateOrder =
      '/common/onboarding-fees/public/create-order';

  // Maps: road distance + duration between two points (needs a bearer token).
  static const String mapsDistance = '/common/maps/distance';

  // Availability (status toggle, and location heartbeat — never both at once)
  static const String availability = '/food/delivery/availability';

  // Orders
  static const String ordersAvailable = '/food/delivery/orders/available';
  static const String ordersCurrent = '/food/delivery/orders/current';
  static String orderDetails(String orderId) =>
      '/food/delivery/orders/$orderId';
  static String orderAccept(String orderId) =>
      '/food/delivery/orders/$orderId/accept';
  static String orderReject(String orderId) =>
      '/food/delivery/orders/$orderId/reject';
  static String orderReachedPickup(String orderId) =>
      '/food/delivery/orders/$orderId/reached-pickup';
  static String orderConfirmPickup(String orderId) =>
      '/food/delivery/orders/$orderId/confirm-pickup';
  static String orderReachedDrop(String orderId) =>
      '/food/delivery/orders/$orderId/reached-drop';
  static String orderVerifyDropOtp(String orderId) =>
      '/food/delivery/orders/$orderId/verify-drop-otp';
  static String orderComplete(String orderId) =>
      '/food/delivery/orders/$orderId/complete';
  static String orderStatus(String orderId) =>
      '/food/delivery/orders/$orderId/status';

  // Payment collection (cash is recorded by `complete` with paymentMode=cash)
  static String collectQr(String orderId) =>
      '/food/delivery/orders/$orderId/collect/qr';
  static String paymentStatus(String orderId) =>
      '/food/delivery/orders/$orderId/payment-status';

  // Wallet
  static const String wallet = '/food/delivery/wallet';
  static const String walletWithdraw = '/food/delivery/wallet/withdraw';
  static const String walletDepositOrder =
      '/food/delivery/wallet/deposit/order';
  static const String walletDepositVerify =
      '/food/delivery/wallet/deposit/verify';

  // Earnings / trips / settings
  static const String earnings = '/food/delivery/earnings';
  static const String tripHistory = '/food/delivery/trip-history';
  static const String pocketDetails = '/food/delivery/pocket-details';
  static const String earningAddonsActive =
      '/food/delivery/earning-addons/active';
  static const String cashLimit = '/food/delivery/cash-limit';
  static const String emergencyHelp = '/food/delivery/emergency-help';
  static const String referralStats = '/food/delivery/referrals/stats';

  // Support tickets
  static const String supportTickets = '/food/delivery/support-tickets';
  static String supportTicketDetails(String id) =>
      '/food/delivery/support-tickets/$id';

  /// Customer ratings this rider received.
  static const String myRatings = '/food/delivery/ratings';

  /// Order chat history (`:orderId` = Mongo `_id` or order code).
  static String orderChat(String orderId) => '/food/orders/$orderId/chat';

  // Push notifications
  static const String fcmTokenSaveMobile = '/fcm-tokens/mobile/save';
  static const String fcmTokenRemove = '/fcm-tokens/remove';
  static const String notificationsInbox = '/food/notifications/inbox';
  static String notificationRead(String id) => '/food/notifications/$id/read';
  static String notificationDelete(String id) => '/food/notifications/$id';
  static const String notificationsDeleteAll = '/food/notifications/inbox/all';
}
