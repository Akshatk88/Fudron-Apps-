import '../../core/network/api_response.dart';
import '../../data/models/food_model.dart';
import '../model/restaurant_menu_category.dart';
import '../repository/restaurant_repository.dart';
import '../../core/utils/localizations.dart';

/// Business domain service for restaurant menu processing, category extraction,
/// and filtering.
class RestaurantService {
  final RestaurantRepository _repository;

  RestaurantService(this._repository);

  Future<ApiResponse<List<FoodModel>>> getMenu(String restaurantId) {
    return _repository.getRestaurantMenu(restaurantId);
  }

  /// Ids for the two categories the app adds itself: "Recommended" (dishes the
  /// restaurant marked as recommended) and "Other" (dishes filed under none).
  static const String recommendedId = 'recommended';
  static const String _otherId = 'other';

  /// The category key for [item]: the backend category id, or its name when the
  /// id is missing, so two sections of the same name stay one chip.
  static String _keyFor(FoodModel item) {
    if (item.categoryId.trim().isNotEmpty) return item.categoryId.trim();
    final name = item.categoryName.trim().toLowerCase();
    return name.isEmpty ? _otherId : 'name:$name';
  }

  /// Every category an item belongs to: the one its restaurant filed it under,
  /// plus "Recommended" when the restaurant marked it so.
  Set<String> _categoryIdsFor(FoodModel item) => {
    if (item.isPopular) recommendedId,
    _keyFor(item),
  };

  /// The restaurant's own menu categories, in its menu order, each with its
  /// item count.
  List<RestaurantMenuCategory> extractCategories(List<FoodModel> items) {
    if (items.isEmpty) return const [];

    final names = <String, String>{};
    final counts = <String, int>{};
    for (final item in items) {
      final key = _keyFor(item);
      final name = item.categoryName.trim();
      names.putIfAbsent(
        key,
        () => name.isEmpty ? appL10n.menuCategoryOther : name,
      );
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final recommended = items.where((f) => f.isPopular).length;

    return [
      RestaurantMenuCategory(
        id: 'all',
        name: appL10n.filterAll,
        itemCount: items.length,
      ),
      if (recommended > 0)
        RestaurantMenuCategory(
          id: recommendedId,
          name: appL10n.menuCategoryRecommended,
          itemCount: recommended,
        ),
      // "Other" last, after every real category.
      for (final key in names.keys.where((k) => k != _otherId))
        RestaurantMenuCategory(
          id: key,
          name: _titleCase(names[key]!),
          itemCount: counts[key]!,
        ),
      if (counts.containsKey(_otherId))
        RestaurantMenuCategory(
          id: _otherId,
          name: appL10n.menuCategoryOther,
          itemCount: counts[_otherId]!,
        ),
    ];
  }

  /// Backend names arrive in whatever case the restaurant typed ("south
  /// indian"); chips read as a set only when shown consistently.
  static String _titleCase(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  /// Groups items by category id, in [categories] order.
  Map<String, List<FoodModel>> groupByCategory(
    List<FoodModel> items,
    List<RestaurantMenuCategory> categories,
  ) {
    final map = <String, List<FoodModel>>{};
    for (final cat in categories) {
      if (cat.id == 'all') continue;
      final matched = items
          .where((f) => _categoryIdsFor(f).contains(cat.id))
          .toList();
      if (matched.isNotEmpty) map[cat.id] = matched;
    }
    return map;
  }

  /// Splits one category's dishes by subcategory, keeping menu order.
  static List<({String id, String name, List<FoodModel> items})>
  groupBySubCategory(List<FoodModel> items) {
    final groups = <String, List<FoodModel>>{};
    for (final f in items) {
      groups.putIfAbsent(f.subCategoryId, () => []).add(f);
    }
    return [
      if (groups[''] case final direct?) (id: '', name: '', items: direct),
      for (final e in groups.entries)
        if (e.key.isNotEmpty)
          (id: e.key, name: e.value.first.subCategoryName, items: e.value),
    ];
  }

  /// Filters food items based on query, selected category, veg/non-veg toggles,
  /// and rating.
  List<FoodModel> filterMenu({
    required List<FoodModel> items,
    required String query,
    required String categoryId,
    required bool isVegOnly,
    required bool isNonVegOnly,
    required bool isMinRating4,
  }) {
    var result = List<FoodModel>.from(items);

    // 1.
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isNotEmpty) {
      result = result.where((f) {
        final matchesName = f.name.toLowerCase().contains(cleanQuery);
        final matchesDesc = f.description.toLowerCase().contains(cleanQuery);
        final matchesSub = f.subCategoryName.toLowerCase().contains(cleanQuery);
        return matchesName || matchesDesc || matchesSub;
      }).toList();
    }

    // 2.
    if (categoryId != 'all') {
      result = result
          .where((f) => _categoryIdsFor(f).contains(categoryId))
          .toList();
    }

    // 3.
    if (isVegOnly) {
      result = result.where((f) => f.isVeg).toList();
    } else if (isNonVegOnly) {
      result = result.where((f) => !f.isVeg).toList();
    }

    // 4.
    if (isMinRating4) {
      result = result.where((f) => f.rating >= 4.0).toList();
    }

    return result;
  }
}
