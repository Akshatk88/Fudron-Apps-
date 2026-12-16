import 'dart:convert';
import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/error/failures.dart';
import '../../domain/repository/favorites_repository.dart';
import '../datasources/favorites_remote_datasource.dart';
import '../models/food_model.dart';
import '../models/restaurant_model.dart';

/// Favorites store with backend sync and a SharedPreferences copy.
class FavoritesRepositoryImpl implements FavoritesRepository {
  static const _keyRestaurant = 'favorite_restaurant_ids';
  static const _keyFood = 'favorite_food_ids';
  static const _keyRestaurantModels = 'favorite_restaurants_v1';
  static const _keyFoodModels = 'favorite_foods_v1';

  final FavoritesRemoteDataSource? _remote;

  const FavoritesRepositoryImpl([this._remote]);

  @override
  Future<Set<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyRestaurant)?.toSet() ?? <String>{};
  }

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyRestaurant, ids.toList());
  }

  @override
  Future<Set<String>> getFavoriteFoodIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyFood)?.toSet() ?? <String>{};
  }

  @override
  Future<void> saveFavoriteFoodIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyFood, ids.toList());
  }

  @override
  Future<List<RestaurantModel>> getLocalFavoriteRestaurants() async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(
      prefs.getStringList(_keyRestaurantModels),
      RestaurantModel.fromJson,
    );
  }

  @override
  Future<List<FoodModel>> getLocalFavoriteFoods() async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(prefs.getStringList(_keyFoodModels), FoodModel.fromJson);
  }

  @override
  Future<void> toggleFavoriteRestaurant(
    String restaurantId,
    bool isFavorite, [
    RestaurantModel? restaurant,
  ]) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_keyRestaurant)?.toSet() ?? <String>{};
    isFavorite ? ids.add(restaurantId) : ids.remove(restaurantId);

    final models = await getLocalFavoriteRestaurants()
      ..removeWhere((r) => r.id == restaurantId);
    if (isFavorite && restaurant != null) models.insert(0, restaurant);

    await _sync(
      () => _remote!.toggleFavoriteRestaurant(restaurantId, isFavorite),
      label: 'restaurant $restaurantId',
    );
    await prefs.setStringList(_keyRestaurant, ids.toList());
    await prefs.setStringList(_keyRestaurantModels, _encode(models));
  }

  @override
  Future<void> toggleFavoriteFood(
    String foodId,
    bool isFavorite, [
    FoodModel? food,
  ]) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_keyFood)?.toSet() ?? <String>{};
    isFavorite ? ids.add(foodId) : ids.remove(foodId);

    final models = await getLocalFavoriteFoods()
      ..removeWhere((f) => f.id == foodId);
    if (isFavorite && food != null) models.insert(0, food);

    await _sync(
      () => _remote!.toggleFavoriteFood(foodId, isFavorite),
      label: 'food $foodId',
    );
    await prefs.setStringList(_keyFood, ids.toList());
    await prefs.setStringList(_keyFoodModels, _encode(models));
  }

  /// Sends a toggle to the server.
  Future<void> _sync(
    Future<void> Function() call, {
    required String label,
  }) async {
    if (_remote == null) return;
    try {
      await call();
    } on NotFoundFailure {
      developer.log(
        '[FAVORITE] Server has no favourites endpoint; kept $label on device',
        name: 'FAVORITE',
      );
    } catch (e) {
      developer.log(
        '[FAVORITE] [Repository Error] Toggle $label failed: $e',
        name: 'FAVORITE',
      );
      rethrow;
    }
  }

  @override
  Future<FavoritesResponse?> getRemoteFavorites() async {
    if (_remote == null) return null;
    try {
      final res = await _remote.getFavorites();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyRestaurant, res.restaurantIds.toList());
      await prefs.setStringList(_keyFood, res.foodIds.toList());
      await prefs.setStringList(_keyRestaurantModels, _encode(res.restaurants));
      await prefs.setStringList(_keyFoodModels, _encode(res.foods));
      return res;
    } catch (e) {
      // Includes the 404 of a server without favourites: the device copy stays
      // as it is.
      developer.log(
        '[FAVORITE] Repository getRemoteFavorites Error: $e',
        name: 'FAVORITE',
      );
      return null;
    }
  }

  @override
  Future<void> syncWithBackend() async {
    await getRemoteFavorites();
  }

  @override
  Future<void> clearLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRestaurant);
    await prefs.remove(_keyFood);
    await prefs.remove(_keyRestaurantModels);
    await prefs.remove(_keyFoodModels);
  }

  static List<String> _encode(List<dynamic> models) => [
    for (final m in models) jsonEncode(m.toJson()),
  ];

  static List<T> _decode<T>(
    List<String>? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final out = <T>[];
    for (final s in raw ?? const <String>[]) {
      try {
        out.add(fromJson((jsonDecode(s) as Map).cast<String, dynamic>()));
      } catch (_) {
        // A stale or corrupt entry is skipped rather than losing the rest.
      }
    }
    return out;
  }
}
