import '../../data/datasources/favorites_remote_datasource.dart';
import '../../data/models/food_model.dart';
import '../../data/models/restaurant_model.dart';

/// Contract for favorited restaurant and food IDs, synchronized with backend.
abstract class FavoritesRepository {
  Future<Set<String>> getFavoriteIds();
  Future<void> saveFavoriteIds(Set<String> ids);

  Future<Set<String>> getFavoriteFoodIds();
  Future<void> saveFavoriteFoodIds(Set<String> ids);

  /// The favourited restaurants and dishes as last saved on this device.
  Future<List<RestaurantModel>> getLocalFavoriteRestaurants();
  Future<List<FoodModel>> getLocalFavoriteFoods();

  Future<FavoritesResponse?> getRemoteFavorites();
  Future<void> syncWithBackend();
  Future<void> toggleFavoriteRestaurant(
    String restaurantId,
    bool isFavorite, [
    RestaurantModel? restaurant,
  ]);
  Future<void> toggleFavoriteFood(
    String foodId,
    bool isFavorite, [
    FoodModel? food,
  ]);

  /// Drops the cached ids.
  Future<void> clearLocal();
}
