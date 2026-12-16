import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../di/catalog_providers.dart';

/// Which restaurants actually serve each category right now, built from the
/// menus of the restaurants on Home (the user's zone).
class ZoneMenuCategories {
  const ZoneMenuCategories({this.byId = const {}, this.byName = const {}});

  /// Restaurant ids per backend category id.
  final Map<String, Set<String>> byId;

  /// Restaurant ids per lower-cased category name — a restaurant's menu section
  /// can carry its own id for a category the global list also has.
  final Map<String, Set<String>> byName;

  /// The restaurants that have an available dish in [category].
  Set<String> restaurantsFor(CategoryModel category) => {
    ...?byId[category.id.trim()],
    ...?byName[category.name.trim().toLowerCase()],
  };

  bool serves(CategoryModel category) => restaurantsFor(category).isNotEmpty;
}

/// Cache key for [zoneMenuCategoriesProvider]: the restaurant ids, sorted, so
/// the same set of restaurants reuses the index instead of fetching again.
String zoneMenuCategoriesKey(Iterable<RestaurantModel> restaurants) {
  final ids = {
    for (final r in restaurants)
      if (r.id.isNotEmpty) r.id,
  }.toList()..sort();
  return ids.join(',');
}

final zoneMenuCategoriesProvider =
    FutureProvider.family<ZoneMenuCategories, String>((ref, key) async {
      if (key.isEmpty) return const ZoneMenuCategories();
      final source = ref.watch(catalogRemoteDataSourceProvider);

      final byId = <String, Set<String>>{};
      final byName = <String, Set<String>>{};
      await Future.wait([
        for (final restaurantId in key.split(','))
          () async {
            try {
              final categories = await source.getRestaurantMenuCategories(
                restaurantId,
              );
              for (final c in categories) {
                if (c.id.isNotEmpty) {
                  (byId[c.id] ??= {}).add(restaurantId);
                }
                (byName[c.name.toLowerCase()] ??= {}).add(restaurantId);
              }
            } catch (_) {
              // A menu that fails to load just contributes nothing.
            }
          }(),
      ]);
      return ZoneMenuCategories(byId: byId, byName: byName);
    });
