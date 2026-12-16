import '../../domain/model/search_result.dart';
import '../models/food_model.dart';
import 'catalog_remote_datasource.dart';

abstract class SearchRemoteDataSource {
  Future<List<SearchResult>> searchHome(String query);
  Future<List<SearchResult>> searchStore99(String query);
}

/// Server-side search via `GET /food/search/unified`.
class SearchRemoteDataSourceImpl implements SearchRemoteDataSource {
  final CatalogRemoteDataSource _catalog;
  final String? Function() _zoneId;

  const SearchRemoteDataSourceImpl(this._catalog, this._zoneId);

  @override
  Future<List<SearchResult>> searchHome(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final results = <SearchResult>[];

    final found = await _catalog.search(trimmed, zoneId: _zoneId(), limit: 30);
    for (final r in found.restaurants) {
      results.add(
        SearchResult(
          id: r.id,
          title: r.name,
          subtitle: r.tags.isEmpty ? r.deliveryTime : r.tags.join(', '),
          imageUrl: r.imageUrl,
          type: SearchResultType.restaurant,
          rating: r.rating,
          reviewCount: r.reviewCount,
          deliveryTime: r.deliveryTime,
          rawItem: r,
        ),
      );
    }

    results.addAll(_toDishResults(found.foods, SearchResultType.food));
    return results;
  }

  /// Dishes for the ₹99 store: the same search, kept to items priced ₹99 or
  /// less — the rule the store's own rail uses.
  @override
  Future<List<SearchResult>> searchStore99(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final found = await _catalog.search(trimmed, zoneId: _zoneId(), limit: 30);
    return _toDishResults(
      found.foods.where((f) => f.price <= 99),
      SearchResultType.store99,
    );
  }

  List<SearchResult> _toDishResults(
    Iterable<FoodModel> foods,
    SearchResultType type,
  ) {
    return foods
        .map(
          (f) => SearchResult(
            id: f.id,
            title: f.name,
            subtitle: f.description,
            imageUrl: f.imageUrl,
            type: type,
            price: f.price,
            originalPrice: f.originalPrice,
            rating: f.rating,
            reviewCount: f.reviewCount,
            isVeg: f.isVeg,
            restaurantId: f.restaurantId,
            deliveryTime: f.deliveryTime,
            rawItem: f,
          ),
        )
        .toList();
  }
}
