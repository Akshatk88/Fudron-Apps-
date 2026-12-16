import '../../core/constants/app_constants.dart';
import '../../core/utils/localizations.dart';

/// Business logic and utility for product deep linking and sharing.
class DeepLinkService {
  static const String appScheme = 'fudron';

  /// The host shared links are built on.
  static const String webHost = AppConstants.hostUrl;

  /// Deep link to a single dish.
  static String generateProductDeepLink({
    required String productId,
    required String restaurantId,
  }) {
    final query = Uri(
      queryParameters: {
        'id': productId,
        if (restaurantId.isNotEmpty) 'restaurantId': restaurantId,
      },
    ).query;
    return '$webHost/food-detail?$query';
  }

  /// Deep link to a restaurant's page.
  static String generateRestaurantDeepLink({required String restaurantId}) {
    return '$webHost/restaurant-detail/$restaurantId';
  }

  /// Generates human-friendly share text containing product info and the deep
  /// link.
  static String generateProductShareText({
    required String productName,
    String? restaurantName,
    required String productId,
    required String restaurantId,
  }) {
    final link = generateProductDeepLink(
      productId: productId,
      restaurantId: restaurantId,
    );
    final prefix = (restaurantName != null && restaurantName.isNotEmpty)
        ? appL10n.shareProductFromRestaurant(productName, restaurantName)
        : appL10n.shareProduct(productName);
    return '$prefix\n\n${appL10n.shareOrderNowOnFudron}\n$link';
  }

  /// Generates human-friendly share text for a restaurant.
  static String generateRestaurantShareText({
    required String restaurantName,
    required String restaurantId,
    String? cuisines,
  }) {
    final link = generateRestaurantDeepLink(restaurantId: restaurantId);
    final descriptor = (cuisines != null && cuisines.isNotEmpty)
        ? '$restaurantName ($cuisines)'
        : restaurantName;
    return '${appL10n.shareRestaurant(descriptor)}\n\n'
        '${appL10n.shareOrderNowOnFudron}\n$link';
  }

  /// Parses a deep link Uri to extract product ID and restaurant ID.
  static ({String? productId, String? restaurantId}) parseDeepLink(Uri uri) {
    final path = uri.path;
    if (path == '/food' ||
        path == '/food-detail' ||
        uri.host == 'food' ||
        uri.host == 'food-detail') {
      final id = uri.queryParameters['id'] ?? uri.queryParameters['productId'];
      final rId =
          uri.queryParameters['restaurantId'] ?? uri.queryParameters['rId'];
      return (productId: id, restaurantId: rId);
    }
    return (productId: null, restaurantId: null);
  }

  /// Extracts a restaurant id from a restaurant deep link, or null.
  static String? parseRestaurantDeepLink(Uri uri) {
    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments.first == 'restaurant-detail') {
      return segments[1].isEmpty ? null : segments[1];
    }
    // Custom-scheme form: fudron://restaurant-detail/<id>
    if (uri.host == 'restaurant-detail' && segments.isNotEmpty) {
      return segments.first.isEmpty ? null : segments.first;
    }
    return null;
  }
}
