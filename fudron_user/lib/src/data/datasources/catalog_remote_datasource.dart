import 'dart:math' as math;

import '../../core/config/api_config.dart';
import '../../core/error/failures.dart';
import '../../core/network/api_client.dart';
import '../models/advertisement_model.dart';
import '../models/category_model.dart';
import '../models/food_model.dart';
import '../models/food_variant.dart';
import '../models/promo_banner_model.dart';
import '../models/restaurant_model.dart';
import '../models/restaurant_review_model.dart';
import '../models/zone_model.dart';

/// Transport for every public discovery endpoint: zones, banners, categories,
/// restaurants, menus, the cross-restaurant food feed, offers and search.
class CatalogRemoteDataSource {
  final ApiClient _client;

  const CatalogRemoteDataSource(this._client);

  static const _cacheTtl = Duration(minutes: 3);

  // zones

  Future<ZoneModel> detectZone({
    required double lat,
    required double lng,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.zoneDetect,
      query: {'lat': lat, 'lng': lng},
      auth: false,
    );
    return ZoneModel.fromApi(data);
  }

  // home

  /// `GET /food/hero-banners/public` → `{ banners }`.
  Future<List<String>> getHeroBannerImages({String? zoneId}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.heroBanners,
      query: {'zoneId': zoneId},
      auth: false,
      cacheTtl: _cacheTtl,
    );
    return ((data['banners'] as List?) ?? const [])
        .whereType<Map>()
        .map((b) => ApiConfig.resolveMedia(b['imageUrl'] as String?))
        .where((url) => url.isNotEmpty)
        .toList();
  }

  /// Admin-managed promo banners for the home carousel.
  Future<List<PromoBannerModel>> getPromoBanners({String? zoneId}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.promoBanners,
      query: {'zoneId': zoneId},
      auth: false,
      cacheTtl: _cacheTtl,
    );
    return ((data['banners'] as List?) ?? const [])
        .whereType<Map>()
        .map((b) => PromoBannerModel.fromApi(b.cast<String, dynamic>()))
        .where((b) => b.imageUrl.isNotEmpty)
        .toList();
  }

  /// `GET /food/advertisements/public?zoneId=` → `{ advertisements }`.
  Future<List<AdvertisementModel>> getAdvertisements({String? zoneId}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.advertisements,
      query: {'zoneId': zoneId},
      auth: false,
      cacheTtl: const Duration(seconds: 60),
    );
    return AdvertisementModel.listFromApi(data);
  }

  /// `POST /food/advertisements/:id/track` `{ event }` — impression or click.
  Future<void> trackAdvertisement(String id, String event) async {
    await _client.post<dynamic>(
      ApiPaths.advertisementTrack(id),
      body: {'event': event},
      auth: false,
    );
  }

  List<CategoryModel> _deduplicateCategories(List<CategoryModel> list) {
    final seenIds = <String>{};
    final seenNames = <String>{};
    final result = <CategoryModel>[];
    for (final cat in list) {
      final idKey = cat.id.trim();
      final nameKey = cat.name.trim().toLowerCase();
      if (idKey.isNotEmpty && seenIds.contains(idKey)) continue;
      if (nameKey.isNotEmpty && seenNames.contains(nameKey)) continue;
      if (idKey.isNotEmpty) seenIds.add(idKey);
      if (nameKey.isNotEmpty) seenNames.add(nameKey);
      result.add(cat);
    }
    return result;
  }

  Future<List<CategoryModel>> getExploreIcons() async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.exploreIcons,
      auth: false,
      cacheTtl: _cacheTtl,
    );
    final raw = ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => CategoryModel.fromApi(e.cast<String, dynamic>()))
        .toList();
    return _deduplicateCategories(raw);
  }

  Future<List<CategoryModel>> getCategories({
    String? zoneId,
    void Function(List<CategoryModel>)? onCache,
  }) async {
    List<CategoryModel> parse(Map<String, dynamic> data) {
      final raw = ((data['categories'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => CategoryModel.fromApi(e.cast<String, dynamic>()))
          .toList();
      return _deduplicateCategories(raw);
    }

    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.categories,
      query: {'zoneId': zoneId},
      auth: false,
      cacheTtl: _cacheTtl,
      onCache: onCache == null ? null : (cached) => onCache(parse(cached)),
    );
    return parse(data);
  }

  // restaurants

  Future<List<RestaurantModel>> getRestaurants({
    String? zoneId,
    double? lat,
    double? lng,
    double? radiusKm,
    String? cuisine,
    String? sortBy,
    int page = 1,
    int limit = 50,
    void Function(List<RestaurantModel>)? onCache,
  }) async {
    List<RestaurantModel> parse(Map<String, dynamic> data) =>
        ((data['restaurants'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => RestaurantModel.fromApi(e.cast<String, dynamic>()))
            .toList();

    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.restaurants,
      query: {
        'page': page,
        'limit': limit,
        'zoneId': zoneId,
        'lat': lat,
        'lng': lng,
        'radiusKm': radiusKm,
        'cuisine': cuisine,
        'sortBy': sortBy,
      },
      auth: false,
      cacheTtl: _cacheTtl,
      onCache: onCache == null ? null : (cached) => onCache(parse(cached)),
    );
    return parse(data);
  }

  /// [lat]/[lng] are optional but drive `distanceInKm` in the response — the
  /// backend has nothing to measure from without them, and the detail screen
  /// then shows 0.0 km.
  Future<RestaurantModel?> getRestaurantById(
    String id, {
    double? lat,
    double? lng,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.restaurantById(id),
      auth: false,
      cacheTtl: _cacheTtl,
    );
    final r = data['restaurant'];
    if (r is! Map) return null;
    final json = Map<String, dynamic>.from(r.cast<String, dynamic>());
    // The detail route carries no outletTimings, so open/closed could not be
    // decided and a closed outlet looked open.
    if (json['outletTimings'] == null) {
      try {
        final t = await _client.get<Map<String, dynamic>>(
          ApiPaths.restaurantTimings(id),
          auth: false,
        );
        final timings = t['outletTimings'];
        if (timings is Map) json['outletTimings'] = timings;
      } catch (_) {
        // Without timings the open state falls back to isAcceptingOrders.
      }
    }
    if (json['distanceInKm'] == null && lat != null && lng != null) {
      final model = RestaurantModel.fromApi(json);
      final rLat = model.latitude;
      final rLng = model.longitude;
      if (rLat != null && rLng != null && (rLat != 0 || rLng != 0)) {
        json['distanceInKm'] = _haversineKm(lat, lng, rLat, rLng);
      }
    }
    return RestaurantModel.fromApi(json);
  }

  /// `GET /restaurants/:id/reviews` — public, newest first.
  Future<RestaurantReviewsPage> getRestaurantReviews(
    String restaurantId, {
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.restaurantReviews(restaurantId),
      query: {'page': page, 'limit': limit},
      auth: false,
    );
    return RestaurantReviewsPage.fromJson(data);
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return double.parse(
      (r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))).toStringAsFixed(1),
    );
  }

  /// `GET /restaurants/:id/menu` — flattened to the item list the menu screen
  /// consumes, in the restaurant's own section order.
  Future<List<FoodModel>> getRestaurantMenu(String restaurantId) async {
    final items = <FoodModel>[];
    for (final (:section, :item) in await _menuItems(restaurantId)) {
      final json = item.cast<String, dynamic>();
      if ((json['categoryId'] ?? '').toString().isEmpty) {
        json['categoryId'] = section['categoryId'] ?? section['id'];
      }
      if ((json['categoryName'] ?? json['category'] ?? '').toString().isEmpty) {
        json['categoryName'] = section['name'];
      }
      items.add(FoodModel.fromApi(json, restaurantId: restaurantId));
    }
    return items;
  }

  /// The categories a restaurant actually serves right now: each menu section
  /// with at least one available item (priced at most [maxPrice], if given), as
  /// `(id, name)`.
  Future<List<({String id, String name})>> getRestaurantMenuCategories(
    String restaurantId, {
    double? maxPrice,
  }) async {
    final seen = <String>{};
    final result = <({String id, String name})>[];
    for (final (:section, :item) in await _menuItems(restaurantId)) {
      if (item['isAvailable'] == false) continue;
      final price = (item['price'] as num?)?.toDouble() ?? 0;
      if (maxPrice != null && price > maxPrice) continue;
      final id =
          (item['categoryId'] ?? section['categoryId'] ?? section['id'] ?? '')
              .toString();
      final name =
          (item['categoryName'] ?? item['category'] ?? section['name'] ?? '')
              .toString()
              .trim();
      if (name.isEmpty || !seen.add('$id|${name.toLowerCase()}')) continue;
      result.add((id: id, name: name));
    }
    return result;
  }

  /// Every menu item with the category section it sits in.
  Future<List<({Map section, Map item})>> _menuItems(
    String restaurantId,
  ) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.restaurantMenu(restaurantId),
      auth: false,
      cacheTtl: _cacheTtl,
    );
    final menu = data['menu'];
    return menu is Map ? flattenMenuSections(menu['sections']) : const [];
  }

  /// Flattens menu sections, tagging each subsection item with its subcategory.
  static List<({Map section, Map item})> flattenMenuSections(Object? sections) {
    final out = <({Map section, Map item})>[];
    void walk(Map category, Map node) {
      final isSub = !identical(category, node);
      for (final item in (node['items'] as List?) ?? const []) {
        if (item is! Map) continue;
        final json = Map<String, dynamic>.from(item);
        if (isSub) {
          json['subCategoryId'] ??= node['subCategoryId'] ?? node['id'];
          json['subCategoryName'] ??= node['name'];
        }
        out.add((section: category, item: json));
      }
      for (final sub in (node['subsections'] as List?) ?? const []) {
        if (sub is Map) walk(category, sub);
      }
    }

    for (final section in (sections as List?) ?? const []) {
      if (section is Map) walk(section, section);
    }
    return out;
  }

  /// Set once the server answers 404 for `/public/foods`, so the rest of the
  /// session goes straight to [_dishesFromMenus] instead of asking again.
  static bool _publicFoodsMissing = true;

  /// `GET /food/restaurant/restaurants/under-99?zoneId=` → `{ restaurants: [{
  /// id (Mongo _id), name, menuItems: [...] }] }`.
  Future<List<FoodModel>> getUnder99Foods({String? zoneId}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.under99Restaurants,
      query: {'zoneId': zoneId},
      auth: false,
      cacheTtl: _cacheTtl,
    );
    final out = <FoodModel>[];
    final seen = <String>{};
    for (final r in (data['restaurants'] as List?) ?? const []) {
      if (r is! Map) continue;
      final rid = (r['id'] ?? r['_id'] ?? '').toString();
      final rName = (r['name'] ?? r['restaurantName'] ?? '').toString();
      for (final item in (r['menuItems'] as List?) ?? const []) {
        if (item is! Map) continue;
        final json = Map<String, dynamic>.from(item.cast<String, dynamic>());
        json['categoryName'] ??= json['category'];
        json['restaurantName'] ??= rName;
        final food = FoodModel.fromApi(json, restaurantId: rid);
        if (food.id.isNotEmpty && seen.add(food.id)) out.add(food);
      }
    }
    return out;
  }

  /// Cross-restaurant dish feed.
  Future<List<FoodModel>> getPublicFoods({
    String? zoneId,
    String? categorySlug,
    String? promo,
    int limit = 200,
    void Function(List<FoodModel>)? onCache,
  }) async {
    List<FoodModel> parse(Map<String, dynamic> data) =>
        ((data['foods'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => FoodModel.fromApi(e.cast<String, dynamic>()))
            .toList();

    if (!_publicFoodsMissing) {
      try {
        final data = await _client.get<Map<String, dynamic>>(
          ApiPaths.publicFoods,
          query: {
            'limit': limit,
            'zoneId': zoneId,
            'categorySlug': categorySlug,
            'promo': promo,
          },
          auth: false,
          cacheTtl: _cacheTtl,
          onCache: onCache == null ? null : (cached) => onCache(parse(cached)),
        );
        return parse(data);
      } on NotFoundFailure {
        _publicFoodsMissing = true;
      }
    }
    if (promo == 'switch99') {
      try {
        String slug(String s) =>
            s.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
        final wanted = categorySlug == null ? null : slug(categorySlug);
        final foods = (await getUnder99Foods(zoneId: zoneId))
            .where(
              (f) =>
                  wanted == null ||
                  slug(f.categoryId) == wanted ||
                  slug(f.categoryName) == wanted,
            )
            .take(limit)
            .toList();
        if (foods.isNotEmpty) return foods;
      } catch (_) {
        // fall through to the menu-built feed
      }
    }
    return _dishesFromMenus(
      zoneId: zoneId,
      categorySlug: categorySlug,
      promo: promo,
      limit: limit,
    );
  }

  /// The available dishes on the menus of the zone's restaurants, filtered like
  /// `/public/foods`: [promo] caps the price, [categorySlug] matches a category
  /// id or name.
  Future<List<FoodModel>> _dishesFromMenus({
    String? zoneId,
    String? categorySlug,
    String? promo,
    required int limit,
  }) async {
    final maxPrice = switch (promo) {
      'switch99' => 99.0,
      'under-250' => 250.0,
      _ => null,
    };
    String slug(String s) =>
        s.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final wanted = categorySlug == null ? null : slug(categorySlug);

    final restaurants = await getRestaurants(zoneId: zoneId, limit: 50);
    final perRestaurant = await Future.wait([
      for (final r in restaurants)
        () async {
          try {
            final dishes = <FoodModel>[];
            for (final (:section, :item) in await _menuItems(r.id)) {
              if (item['isAvailable'] == false) continue;
              final json = item.cast<String, dynamic>();
              json['categoryId'] ??= section['categoryId'] ?? section['id'];
              json['categoryName'] ??= section['name'];
              json['restaurantName'] ??= r.name;
              final food = FoodModel.fromApi(json, restaurantId: r.id);
              if (food.id.isEmpty) continue;
              if (maxPrice != null && food.price > maxPrice) continue;
              if (wanted != null &&
                  slug(food.categoryId) != wanted &&
                  slug(food.categoryName) != wanted) {
                continue;
              }
              dishes.add(food);
            }
            return dishes;
          } catch (_) {
            // A menu that fails to load just contributes nothing.
            return const <FoodModel>[];
          }
        }(),
    ]);

    // Round-robin across restaurants so one big menu does not fill the rail.
    final seen = <String>{};
    final mixed = <FoodModel>[];
    for (var i = 0; ; i++) {
      var any = false;
      for (final list in perRestaurant) {
        if (i < list.length) {
          any = true;
          if (seen.add(list[i].id)) mixed.add(list[i]);
        }
      }
      if (!any) break;
    }
    mixed.sort((a, b) => (b.isPopular ? 1 : 0) - (a.isPopular ? 1 : 0));
    return mixed.take(limit).toList();
  }

  /// `GET /restaurants/:id/addons` → `{ addons }`.
  Future<List<FoodAddon>> getAddons(String restaurantId) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.restaurantAddons(restaurantId),
      auth: false,
    );
    return ((data['addons'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => FoodAddon.fromApi(e.cast<String, dynamic>()))
        .where((a) => a.name.isNotEmpty)
        .toList();
  }

  // search

  /// `GET /food/search/unified` — the restaurants that match [query] by name,
  /// cuisine or a dish, plus the matching dishes themselves.
  Future<({List<RestaurantModel> restaurants, List<FoodModel> foods})> search(
    String query, {
    String? zoneId,
    double? lat,
    double? lng,
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.searchUnified,
      query: {
        'q': query,
        'zoneId': zoneId,
        'lat': lat,
        'lng': lng,
        'page': page,
        'limit': limit,
      },
      auth: false,
    );

    final lower = query.trim().toLowerCase();
    final restaurants = <RestaurantModel>[];
    final foods = <FoodModel>[];
    final seenFoods = <String>{};

    // Each result is a restaurant doc plus match hints (`matchType`,
    // `matchedDish`, `matchedDishId`).
    final dishRestaurants = <RestaurantModel>[];
    for (final raw in (data['restaurants'] as List?) ?? const []) {
      if (raw is! Map) continue;
      final json = raw.cast<String, dynamic>();
      final restaurant = RestaurantModel.fromApi(json);
      restaurants.add(restaurant);
      final byDish =
          json['matchType'] == 'food' ||
          (json['matchedDishId']?.toString().isNotEmpty ?? false);
      if (byDish && restaurant.id.isNotEmpty) dishRestaurants.add(restaurant);
    }

    final menus = await Future.wait([
      for (final r in dishRestaurants.take(10))
        getRestaurantMenu(r.id).catchError((_) => const <FoodModel>[]),
    ]);
    for (final menu in menus) {
      for (final food in menu) {
        final matches =
            food.name.toLowerCase().contains(lower) ||
            food.description.toLowerCase().contains(lower);
        if (matches && food.id.isNotEmpty && seenFoods.add(food.id)) {
          foods.add(food);
        }
      }
    }
    return (restaurants: restaurants, foods: foods);
  }

  // offers

  /// Raw offer maps — the backend prebuilds `title`, so the UI just renders it.
  Future<List<Map<String, dynamic>>> getOffers({
    String? restaurantId,
    num? subtotal,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.offers,
      query: {'restaurantId': restaurantId, 'subtotal': subtotal},
    );
    return ((data['allOffers'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }
}
