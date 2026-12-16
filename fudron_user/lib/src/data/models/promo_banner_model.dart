import '../../core/config/api_config.dart';

/// A promotional banner shown in the home carousel, uploaded by an admin.
class PromoBannerModel {
  const PromoBannerModel({
    required this.id,
    required this.imageUrl,
    this.title = '',
    this.ctaLink = '',
  });

  final String id;
  final String imageUrl;
  final String title;

  /// Optional destination.
  final String ctaLink;

  /// In-app routes a banner is allowed to open.
  static const _appRoutePrefixes = <String>{
    '/home',
    '/search',
    '/cart',
    '/orders',
    '/all-offers',
    '/store-99',
    '/favorites',
    '/wallet',
    '/referral',
    '/refer-earn',
    '/restaurant-detail',
    '/food-detail',
    '/notifications',
    '/buy-again',
  };

  /// Where a tap should go, or null when the banner is decorative.
  String? get destination {
    final link = ctaLink.trim();
    if (link.isEmpty) return null;

    if (link.startsWith('/')) {
      final matches = _appRoutePrefixes.any(
        (p) => link == p || link.startsWith('$p/') || link.startsWith('$p?'),
      );
      return matches ? link : null;
    }

    final uri = Uri.tryParse(link);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return link;
    }
    return null;
  }

  bool get isTappable => destination != null;

  factory PromoBannerModel.fromApi(Map<String, dynamic> json) {
    return PromoBannerModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      imageUrl: ApiConfig.resolveMedia(
        (json['imageUrl'] ?? json['image']) as String?,
      ),
      title: (json['title'] ?? '').toString(),
      ctaLink: (json['ctaLink'] ?? '').toString(),
    );
  }
}
