import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/menu_items/domain/food_item_model.dart';
import 'package:food_user_application/features/menu_items/domain/menu_section_model.dart';

class MenuRepository {
  MenuRepository(this._dio);

  final Dio _dio;

  Future<List<MenuSectionModel>> getMenu() async {
    final response = await _dio.get('/food/restaurant/menu');
    final data = Map<String, dynamic>.from(response.data as Map);
    // A new outlet may have no menu document yet: treat it as empty.
    final menu = data['menu'] is Map
        ? Map<String, dynamic>.from(data['menu'] as Map)
        : const <String, dynamic>{};
    final sections = menu['sections'] is List
        ? menu['sections'] as List
        : const [];
    return sections
        .whereType<Map>()
        .map((e) => MenuSectionModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<FoodItemModel> createFood({
    required String name,
    required String foodType,
    String description = '',
    required double price,
    double otherPrice = 0,
    String image = '',
    String? categoryId,
    String? subCategoryId,
    bool isAvailable = true,
    bool isRecommended = false,
    String preparationTime = '',
  }) async {
    final response = await _dio.post(
      '/food/restaurant/foods',
      data: {
        'name': name,
        'foodType': foodType,
        'description': description,
        'price': price,
        if (otherPrice > 0) 'otherPrice': otherPrice,
        'image': image,
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
        if (subCategoryId != null && subCategoryId.isNotEmpty)
          'subCategoryId': subCategoryId,
        'isAvailable': isAvailable,
        'isRecommended': isRecommended,
        'preparationTime': preparationTime,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return FoodItemModel.fromJson(
      Map<String, dynamic>.from(data['food'] as Map),
    );
  }

  Future<FoodItemModel> updateFood(
    String id, {
    String? name,
    String? foodType,
    String? description,
    double? price,
    double? otherPrice,
    String? image,
    String? categoryId,
    String? subCategoryId,
    bool? isAvailable,
    bool? isRecommended,
    String? preparationTime,
  }) async {
    final response = await _dio.patch(
      '/food/restaurant/foods/$id',
      data: {
        'name': ?name,
        'foodType': ?foodType,
        'description': ?description,
        'price': ?price,
        'otherPrice': ?otherPrice,
        'image': ?image,
        'categoryId': ?categoryId,
        'subCategoryId': ?subCategoryId,
        // Left out, the server falls back to the dish's old name and re-matches
        // it, so a cleared subcategory would come back.
        if (subCategoryId != null && subCategoryId.isEmpty)
          'subCategoryName': '',
        'isAvailable': ?isAvailable,
        'isRecommended': ?isRecommended,
        'preparationTime': ?preparationTime,
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return FoodItemModel.fromJson(
      Map<String, dynamic>.from(data['food'] as Map),
    );
  }
}

final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  return MenuRepository(ref.watch(dioProvider));
});
