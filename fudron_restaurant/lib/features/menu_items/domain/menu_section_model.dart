import 'package:food_user_application/features/menu_items/domain/food_item_model.dart';

class MenuSectionModel {
  MenuSectionModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.image,
    required this.items,
  });

  factory MenuSectionModel.fromJson(Map<String, dynamic> json) {
    final items = <FoodItemModel>[];
    void collect(Map node, {Map? sub}) {
      final rawItems = node['items'];
      for (final e
          in (rawItems is List ? rawItems : const []).whereType<Map>()) {
        final item = Map<String, dynamic>.from(e);
        if (sub != null) {
          item['subCategoryId'] ??= sub['subCategoryId'] ?? sub['id'];
          item['subCategoryName'] ??= sub['name'];
        }
        items.add(FoodItemModel.fromJson(item));
      }
      final subs = node['subsections'];
      for (final s in (subs is List ? subs : const []).whereType<Map>()) {
        collect(s, sub: s);
      }
    }

    collect(json);
    return MenuSectionModel(
      id: (json['id'] ?? '').toString(),
      categoryId: json['categoryId']?.toString(),
      name: (json['name'] ?? 'Menu').toString(),
      image: (json['image'] ?? '').toString(),
      items: items,
    );
  }

  final String id;
  final String? categoryId;
  final String name;
  final String image;

  /// Every dish: those directly under the category first, then each
  /// subcategory's, in the server's order.
  final List<FoodItemModel> items;
}
