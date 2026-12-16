import '../../core/config/api_config.dart';

class CategoryModel {
  final String id;
  final String name;
  final String imageUrl;

  /// Every server id this category stands for: `/categories/public` merges
  /// same-named categories and lists all of them in `categoryIds`.
  final List<String> ids;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.ids = const [],
  });

  /// True when [categoryId] is this category or one merged into it.
  bool matchesId(String categoryId) =>
      categoryId == id || ids.contains(categoryId);

  /// Maps a backend category (`/food/restaurant/categories/public`) or an
  /// explore icon (`/food/explore-icons/public`, which uses `iconUrl`/`label`).
  factory CategoryModel.fromApi(Map<String, dynamic> json) {
    final id = (json['_id'] ?? json['id'] ?? '').toString();
    return CategoryModel(
      id: id,
      name: (json['name'] ?? json['label'] ?? '').toString(),
      imageUrl: ApiConfig.resolveMedia(
        (json['image'] ?? json['iconUrl']) as String?,
      ),
      ids: [
        id,
        ...((json['categoryIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty && e != id),
      ],
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      imageUrl: json['imageUrl'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'imageUrl': imageUrl};
  }
}
