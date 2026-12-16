import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/category_model.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../home/viewmodels/zone_menu_categories_provider.dart';

/// Search terms to offer before the user types: the admin's food categories
/// that a nearby restaurant really has a dish in.
final searchSuggestionsProvider = Provider<List<String>>((ref) {
  final home = ref.watch(homeViewModelProvider);
  final categories = home.categories.asData?.value ?? const <CategoryModel>[];
  final restaurants = home.nearbyRestaurants.asData?.value;
  if (categories.isEmpty || restaurants == null) return const [];
  final served = ref
      .watch(zoneMenuCategoriesProvider(zoneMenuCategoriesKey(restaurants)))
      .asData
      ?.value;
  if (served == null) return const [];
  return {
    for (final c in categories)
      if (c.name.trim().isNotEmpty && served.serves(c)) c.name.trim(),
  }.take(8).toList();
});
