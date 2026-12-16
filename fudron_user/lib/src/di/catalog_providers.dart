import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/datasources/catalog_remote_datasource.dart';
import '../data/models/food_model.dart';
import '../data/models/food_variant.dart';
import '../data/models/restaurant_model.dart';
import 'network_providers.dart';
import 'location_providers.dart';

/// Discovery transport — shared by the catalog repository, zone detection and
/// search, so they all go through the one Dio instance.
final catalogRemoteDataSourceProvider = Provider<CatalogRemoteDataSource>((
  ref,
) {
  return CatalogRemoteDataSource(ref.watch(apiClientProvider));
});

/// Restaurant-scoped add-ons, cached per restaurant for the session.
final restaurantAddonsProvider = FutureProvider.family<List<FoodAddon>, String>(
  (ref, restaurantId) async {
    if (restaurantId.isEmpty) return const [];
    try {
      return await ref
          .watch(catalogRemoteDataSourceProvider)
          .getAddons(restaurantId);
    } catch (_) {
      return const [];
    }
  },
);

final restaurantByIdProvider = FutureProvider.family<RestaurantModel?, String>((
  ref,
  restaurantId,
) async {
  if (restaurantId.isEmpty) return null;
  try {
    // Without coordinates the backend omits distanceInKm and the detail header
    // shows no distance at all.
    final here = await ref.watch(userLatLngProvider.future);
    return await ref
        .watch(catalogRemoteDataSourceProvider)
        .getRestaurantById(restaurantId, lat: here?.lat, lng: here?.lng);
  } catch (_) {
    return null;
  }
});

/// Resolves any food item by foodId and optional restaurantId from the backend.
final foodByIdProvider =
    FutureProvider.family<FoodModel?, ({String foodId, String restaurantId})>((
      ref,
      args,
    ) async {
      if (args.foodId.isEmpty) return null;
      final dataSource = ref.watch(catalogRemoteDataSourceProvider);

      if (args.restaurantId.isNotEmpty) {
        try {
          final menu = await dataSource.getRestaurantMenu(args.restaurantId);
          final match = menu.where((f) => f.id == args.foodId).firstOrNull;
          if (match != null) return match;
        } catch (_) {}
      }

      try {
        final foods = await dataSource.getPublicFoods(limit: 200);
        return foods.where((f) => f.id == args.foodId).firstOrNull;
      } catch (_) {
        return null;
      }
    });
