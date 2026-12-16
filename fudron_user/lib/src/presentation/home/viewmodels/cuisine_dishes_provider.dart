import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/food_model.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../di/catalog_providers.dart';
import 'home_viewmodel.dart';

/// A cuisine shown in "Popular Cuisines", with the restaurants that list it.
typedef Cuisine = ({String name, List<RestaurantModel> servedBy});

/// The backend has no cuisine catalogue — a cuisine exists only as a tag on
/// restaurants — so the popular ones are the tags carried by the most
/// restaurants.
List<Cuisine> topCuisines(List<RestaurantModel> restaurants, {int limit = 10}) {
  final labels = <String, String>{};
  final served = <String, List<RestaurantModel>>{};
  for (final r in restaurants) {
    for (final tag in r.tags) {
      final key = tag.trim().toLowerCase();
      if (key.isEmpty) continue;
      labels.putIfAbsent(key, () => tag.trim());
      (served[key] ??= []).add(r);
    }
  }
  final keys = served.keys.toList()
    ..sort((a, b) => served[b]!.length.compareTo(served[a]!.length));
  return [
    for (final k in keys.take(limit)) (name: labels[k]!, servedBy: served[k]!),
  ];
}

/// Words that mark a dish as belonging to a cuisine whose name is not itself a
/// dish ("South Indian" → dosa, idli …).
const _dishWordsByCuisine = <String, List<String>>{
  'south indian': [
    'dosa',
    'idli',
    'vada',
    'uttapam',
    'uthappam',
    'sambar',
    'upma',
  ],
  'north indian': [
    'paratha',
    'paneer',
    'naan',
    'roti',
    'kebab',
    'tikka',
    'chaap',
    'curry',
    'thali',
    'biryani',
  ],
  'chinese': [
    'noodle',
    'manchurian',
    'chowmein',
    'momo',
    'fried rice',
    'spring roll',
    'hakka',
  ],
  'italian': ['pizza', 'pasta', 'burger', 'lasagna', 'risotto', 'garlic bread'],
  'bakery': [
    'cake',
    'pastry',
    'bread',
    'cookie',
    'brownie',
    'muffin',
    'croissant',
  ],
  'desserts': [
    'cake',
    'ice cream',
    'brownie',
    'gulab',
    'rasmalai',
    'jalebi',
    'kulfi',
  ],
  'beverages': ['shake', 'juice', 'coffee', 'tea', 'lassi', 'mojito', 'soda'],
};

/// Name words that say where a cuisine comes from, not what it is.
const _genericCuisineWords = {
  'north',
  'south',
  'east',
  'west',
  'indian',
  'food',
  'foods',
  'style',
  'special',
};

List<String> _dishWordsFor(String cuisine) {
  final key = cuisine.toLowerCase().trim();
  final own = key
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2 && !_genericCuisineWords.contains(w))
      .map(
        (w) =>
            w.length > 3 && w.endsWith('s') ? w.substring(0, w.length - 1) : w,
      );
  return {...own, ...?_dishWordsByCuisine[key]}.toList();
}

/// Dish photos per cuisine (keyed by lower-cased cuisine name), best first.
final cuisineDishImagesProvider = FutureProvider<Map<String, List<String>>>((
  ref,
) async {
  final restaurants =
      ref.watch(
        homeViewModelProvider.select((s) => s.nearbyRestaurants.asData?.value),
      ) ??
      const <RestaurantModel>[];
  final cuisines = topCuisines(restaurants);
  if (cuisines.isEmpty) return const {};

  // Menus of the restaurants that list a cuisine, then a few of the rest so a
  // cuisine can also match a dish by name.
  final withTags = restaurants.where((r) => r.tags.isNotEmpty);
  final withoutTags = restaurants.where((r) => r.tags.isEmpty);
  final fetched = [...withTags, ...withoutTags].take(12).toList();

  final remote = ref.watch(catalogRemoteDataSourceProvider);
  final menus = await Future.wait(
    fetched.map((r) async {
      try {
        return await remote
            .getRestaurantMenu(r.id)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        return const <FoodModel>[];
      }
    }),
  );

  final dishesOf = <String, List<FoodModel>>{
    for (var i = 0; i < fetched.length; i++)
      fetched[i].id: [
        for (final f in menus[i])
          if (f.imageUrl.isNotEmpty) f,
      ],
  };
  final allDishes = [for (final d in dishesOf.values) ...d];

  final result = <String, List<String>>{};
  final used = <String>{};
  for (final c in cuisines) {
    final words = _dishWordsFor(c.name);
    final matching = [
      for (final d in allDishes)
        if (words.any('${d.name} ${d.description}'.toLowerCase().contains))
          d.imageUrl,
    ];
    final fromServing = [
      for (final r in c.servedBy)
        for (final d in dishesOf[r.id] ?? const <FoodModel>[]) d.imageUrl,
    ];
    final candidates = {...matching, ...fromServing}.toList();
    final ordered = [
      ...candidates.where((u) => !used.contains(u)),
      ...candidates.where(used.contains),
    ].take(8).toList();
    if (ordered.isNotEmpty) used.add(ordered.first);
    result[c.name.toLowerCase()] = ordered;
  }
  return result;
});
