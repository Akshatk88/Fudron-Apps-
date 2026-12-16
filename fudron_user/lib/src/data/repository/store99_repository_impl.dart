import '../../core/error/failures.dart';
import '../../core/network/api_response.dart';
import '../../domain/model/store99_brand.dart';
import '../../domain/model/store99_cuisine.dart';
import '../../domain/model/store99_product.dart';
import '../../domain/repository/store99_repository.dart';
import '../datasources/catalog_remote_datasource.dart';
import '../models/category_model.dart';
import '../models/food_model.dart';
import '../models/restaurant_model.dart';
import '../../core/utils/localizations.dart';

/// Backend-backed 99 Store.
class Store99RepositoryImpl implements Store99Repository {
  final CatalogRemoteDataSource _remote;
  final String? Function() _zoneId;
  final ({double lat, double lng})? Function() _latLng;

  const Store99RepositoryImpl(this._remote, this._zoneId, this._latLng);

  static const _promo = 'switch99';

  @override
  Future<ApiResponse<List<Store99Cuisine>>> getCuisines() {
    return _guard(() async {
      final here = _latLng();
      final results = await Future.wait([
        _remote.getCategories(zoneId: _zoneId()),
        _remote.getRestaurants(
          zoneId: _zoneId(),
          limit: 50,
          lat: here?.lat,
          lng: here?.lng,
        ),
      ]);
      final categories = results[0] as List<CategoryModel>;
      final restaurants = results[1] as List<RestaurantModel>;

      final ids = <String>{};
      final names = <String>{};
      await Future.wait([
        for (final r in restaurants)
          () async {
            try {
              for (final c in await _remote.getRestaurantMenuCategories(
                r.id,
                maxPrice: 99,
              )) {
                ids.add(c.id);
                names.add(c.name.toLowerCase());
              }
            } catch (_) {
              // A menu that fails to load just contributes nothing.
            }
          }(),
      ]);

      return [
        Store99Cuisine(id: 'all', label: appL10n.filterAll, imagesPath: ''),
        for (final c in categories)
          if (ids.contains(c.id) || names.contains(c.name.trim().toLowerCase()))
            Store99Cuisine(id: c.id, label: c.name, imagesPath: c.imageUrl),
      ];
    });
  }

  @override
  Future<ApiResponse<List<Store99Brand>>> getBrands() {
    return _guard(() async {
      final here = _latLng();
      final restaurants = await _remote.getRestaurants(
        zoneId: _zoneId(),
        limit: 12,
        lat: here?.lat,
        lng: here?.lng,
      );
      return restaurants
          .map(
            (r) => Store99Brand(id: r.id, label: r.name, imageUrl: r.imageUrl),
          )
          .toList();
    });
  }

  @override
  Future<ApiResponse<List<Store99Product>>> getTrendingDishes() {
    return _guard(() async {
      final foods = await _remote.getPublicFoods(
        zoneId: _zoneId(),
        promo: _promo,
        limit: 100,
      );
      return foods.where((f) => f.price <= 99.0).map(_toProduct).toList();
    });
  }

  @override
  Future<ApiResponse<List<Store99Product>>> getExploreProducts({
    String cuisineId = 'all',
    int page = 1,
    int limit = 10,
  }) {
    return _guard(() async {
      final foods = await _remote.getPublicFoods(
        zoneId: _zoneId(),
        promo: _promo,
        categorySlug: cuisineId == 'all' ? null : cuisineId,
        limit: 200,
      );

      final eligibleFoods = foods.where((f) => f.price <= 99.0).toList();

      // Client-side pagination windowing applied on eligible (<= 99) products
      final start = (page - 1) * limit;
      if (start >= eligibleFoods.length) return const <Store99Product>[];
      return eligibleFoods
          .sublist(start, (start + limit).clamp(0, eligibleFoods.length))
          .map(_toProduct)
          .toList();
    });
  }

  @override
  Future<ApiResponse<RestaurantModel?>> getRestaurantForProduct(
    String restaurantId,
  ) => _guard(() => _remote.getRestaurantById(restaurantId));

  Store99Product _toProduct(FoodModel f) {
    return Store99Product(
      id: f.id,
      restaurantId: f.restaurantId,
      restaurantName: f.restaurantName,
      name: f.name,
      description: f.description,
      price: f.price,
      originalPrice: f.originalPrice,
      imageUrl: f.imageUrl,
      rating: f.rating,
      ratingCount: f.reviewCount,
      deliveryTime: f.deliveryTime,
      isVeg: f.isVeg,
      isQuickDelivery: f.isQuickDelivery,
    );
  }

  Future<ApiResponse<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return ApiResponse.success(await run());
    } on Failure catch (f) {
      return ApiResponse<T>.error(f.message);
    } catch (_) {
      return ApiResponse<T>.error(appL10n.errSomethingWentWrongTryAgain);
    }
  }
}
