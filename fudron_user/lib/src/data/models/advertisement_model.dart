import '../../core/config/api_config.dart';

/// A restaurant ad banner from `GET /food/advertisements/public`.
class AdvertisementModel {
  const AdvertisementModel({
    required this.id,
    required this.restaurantId,
    this.title = '',
    this.description = '',
    this.adsType = '',
    this.imageUrl = '',
    this.priority = '2',
    this.restaurantName = '',
  });

  final String id;

  /// Mongo id of the advertised restaurant; the restaurant details endpoint
  /// accepts it as well as the slug.
  final String restaurantId;
  final String title;
  final String description;
  final String adsType;

  /// Absolute URL — uploads are stored on the API server and may come back as a
  /// relative `/uploads/...` path.
  final String imageUrl;

  /// "1" | "2" | "3" — 1 is shown first.
  final String priority;
  final String restaurantName;

  /// An ad is only worth showing when it can be tapped through to a restaurant
  /// and tracked.
  bool get isUsable => id.isNotEmpty && restaurantId.isNotEmpty;

  factory AdvertisementModel.fromApi(Map<String, dynamic> json) {
    String str(Object? v) => v == null ? '' : v.toString().trim();
    final rawRestaurant = json['restaurantId'];
    return AdvertisementModel(
      id: str(json['_id'] ?? json['id']),
      // Always a string id on the public view; tolerate a populated ref too.
      restaurantId: rawRestaurant is Map
          ? str(rawRestaurant['_id'] ?? rawRestaurant['id'])
          : str(rawRestaurant),
      title: str(json['title']),
      description: str(json['description']),
      adsType: str(json['adsType']),
      imageUrl: ApiConfig.resolveMedia(str(json['imageUrl'])),
      priority: str(json['priority']).isEmpty ? '2' : str(json['priority']),
      restaurantName: str(json['restaurantName']),
    );
  }

  /// Parses the `data` payload (`{ advertisements: [...] }`), keeping server
  /// order and dropping entries that cannot be opened or tracked.
  static List<AdvertisementModel> listFromApi(Object? data) {
    final raw = data is Map ? data['advertisements'] : null;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => AdvertisementModel.fromApi(e.cast<String, dynamic>()))
        .where((ad) => ad.isUsable)
        .toList();
  }
}
