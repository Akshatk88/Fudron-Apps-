import '../../core/config/api_config.dart';
import 'food_variant.dart';

class FoodModel {
  final String id;
  final String restaurantId;

  /// Name of the restaurant that sells this dish, when the feed carries it
  /// (cross-restaurant lists like the ₹99 store).
  final String restaurantName;
  final String name;
  final String description;
  final double price;
  final double? originalPrice;
  final String imageUrl;
  final List<String> imageGallery;
  final double rating;
  final int reviewCount;
  final int calories;
  final String deliveryTime;
  final bool isVeg;
  final bool isSpicy;
  final bool isPopular;
  final bool isQuickDelivery;

  /// Size/portion choices.
  final List<FoodVariant> variants;

  /// The menu category the restaurant filed this dish under, as the backend
  /// sends it.
  final String categoryId;
  final String categoryName;

  /// Optional second level under the category.
  final String subCategoryId;
  final String subCategoryName;

  const FoodModel({
    required this.id,
    required this.restaurantId,
    this.restaurantName = '',
    required this.name,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.imageUrl,
    this.imageGallery = const [],
    this.rating = 0.0,
    this.reviewCount = 0,
    this.calories = 0,
    this.deliveryTime = '',
    this.isVeg = false,
    this.isSpicy = false,
    this.isPopular = false,
    this.isQuickDelivery = false,
    this.variants = const [],
    this.categoryId = '',
    this.categoryName = '',
    this.subCategoryId = '',
    this.subCategoryName = '',
  });

  /// "X% OFF" badge value, or null when there's no genuine [originalPrice] to
  /// compare against.
  int? get discountPercent {
    final original = originalPrice;
    if (original == null || original <= 0) return null;
    return (((1 - (price / original)) * 100).clamp(0, 99)).round();
  }

  /// Every image for the dish, primary first, as absolute URLs.
  static List<String> _galleryFrom(Map<String, dynamic> json) {
    final raw = <String?>[
      json['image'] as String?,
      ...((json['images'] as List<dynamic>?) ?? const []).map(
        (e) => e?.toString(),
      ),
    ];

    final seen = <String>{};
    final gallery = <String>[];
    for (final entry in raw) {
      if (entry == null || entry.trim().isEmpty) continue;
      final url = ApiConfig.resolveMedia(entry);
      if (url.isEmpty || !seen.add(url)) continue;
      gallery.add(url);
    }
    return gallery;
  }

  /// A compare-at price, or null when there is no genuine discount to show.
  static String _restaurantNameFrom(Map<String, dynamic> json) {
    final direct = json['restaurantName'];
    if (direct is String && direct.trim().isNotEmpty) return direct.trim();
    final r = json['restaurant'];
    if (r is Map) {
      final n = r['restaurantName'] ?? r['name'];
      if (n is String) return n.trim();
    }
    return '';
  }

  static double? _compareAtPrice(Object? raw, double price) {
    final value = (raw as num?)?.toDouble();
    if (value == null || !value.isFinite) return null;
    return value > price ? value : null;
  }

  /// Maps a backend food/menu item.
  factory FoodModel.fromApi(Map<String, dynamic> json, {String? restaurantId}) {
    final price = (json['price'] as num?)?.toDouble() ?? 0.0;
    return FoodModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      restaurantId: (json['restaurantId'] ?? restaurantId ?? '').toString(),
      restaurantName: _restaurantNameFrom(json),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: price,
      originalPrice: _compareAtPrice(json['otherPrice'], price),
      imageUrl: ApiConfig.resolveMedia(json['image'] as String?),
      imageGallery: _galleryFrom(json),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (json['totalRatings'] as num?)?.toInt() ?? 0,
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      deliveryTime:
          (json['preparationTime'] ??
                  json['prepTime'] ??
                  json['deliveryTime'] ??
                  '')
              .toString(),
      isVeg: (json['foodType']?.toString().toLowerCase() ?? '') == 'veg',
      isPopular: json['isRecommended'] as bool? ?? false,
      isQuickDelivery: json['isQuickDelivery'] as bool? ?? false,
      variants: FoodVariant.listFrom(json),
      categoryId: (json['categoryId'] ?? '').toString(),
      categoryName: (json['categoryName'] ?? json['category'] ?? '').toString(),
      subCategoryId: (json['subCategoryId'] ?? '').toString(),
      subCategoryName: (json['subCategoryName'] ?? '').toString(),
    );
  }

  factory FoodModel.fromJson(Map<String, dynamic> json) {
    return FoodModel(
      id: json['id'] as String,
      restaurantId: json['restaurantId'] as String,
      restaurantName: json['restaurantName'] as String? ?? '',
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      originalPrice: _compareAtPrice(
        json['originalPrice'],
        (json['price'] as num).toDouble(),
      ),
      imageUrl: json['imageUrl'] as String,
      imageGallery:
          (json['imageGallery'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      calories: json['calories'] as int? ?? 0,
      deliveryTime: json['deliveryTime'] as String? ?? '',
      isVeg: json['isVeg'] as bool? ?? false,
      isSpicy: json['isSpicy'] as bool? ?? false,
      isPopular: json['isPopular'] as bool? ?? false,
      isQuickDelivery: json['isQuickDelivery'] as bool? ?? false,
      variants: FoodVariant.listFrom(json),
      categoryId: json['categoryId'] as String? ?? '',
      categoryName: json['categoryName'] as String? ?? '',
      subCategoryId: json['subCategoryId'] as String? ?? '',
      subCategoryName: json['subCategoryName'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'name': name,
      'description': description,
      'price': price,
      'originalPrice': originalPrice,
      'imageUrl': imageUrl,
      'imageGallery': imageGallery,
      'rating': rating,
      'reviewCount': reviewCount,
      'calories': calories,
      'deliveryTime': deliveryTime,
      'isVeg': isVeg,
      'isSpicy': isSpicy,
      'isPopular': isPopular,
      'isQuickDelivery': isQuickDelivery,
      'variants': variants.map((v) => v.toJson()).toList(),
      'categoryId': categoryId,
      'categoryName': categoryName,
      'subCategoryId': subCategoryId,
      'subCategoryName': subCategoryName,
    };
  }
}
