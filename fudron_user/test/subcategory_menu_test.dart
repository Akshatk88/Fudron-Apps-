import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/data/datasources/catalog_remote_datasource.dart';
import 'package:food_user_application/src/data/models/food_model.dart';
import 'package:food_user_application/src/domain/service/restaurant_service.dart';

void main() {
  final sections = [
    {
      'id': 'c1',
      'categoryId': 'c1',
      'name': 'Pizza',
      'items': [
        {
          'id': 'f1',
          'name': 'Plain',
          'price': 100,
          'categoryId': 'c1',
          'categoryName': 'Pizza',
          'subCategoryId': null,
          'subCategoryName': '',
        },
      ],
      'subsections': [
        {
          'id': 's1',
          'subCategoryId': 's1',
          'name': 'Thin Crust',
          'items': [
            {'id': 'f2', 'name': 'Thin A', 'price': 120},
          ],
        },
        {'id': 's2', 'subCategoryId': 's2', 'name': 'Empty', 'items': []},
      ],
    },
  ];

  List<FoodModel> foods() => [
    for (final (:section, :item) in CatalogRemoteDataSource.flattenMenuSections(
      sections,
    ))
      FoodModel.fromApi({
        'categoryId': section['categoryId'],
        'categoryName': section['name'],
        ...item.cast<String, dynamic>(),
      }),
  ];

  test('subsection items are kept, under their category', () {
    final list = foods();
    expect(list.map((f) => f.id), ['f1', 'f2']);
    expect(list.map((f) => f.categoryName).toSet(), {'Pizza'});
    expect(list[0].subCategoryId, '');
    expect(list[1].subCategoryId, 's1');
    expect(list[1].subCategoryName, 'Thin Crust');
  });

  test('groups by subcategory with direct items first', () {
    final groups = RestaurantService.groupBySubCategory(
      foods().reversed.toList(),
    );
    expect(groups.map((g) => g.id), ['', 's1']);
    expect(groups[1].name, 'Thin Crust');
  });

  test('no subcategories gives a single unnamed group', () {
    expect(RestaurantService.groupBySubCategory([foods().first]).single.id, '');
  });

  test('survives the local cache round trip', () {
    final f = FoodModel.fromJson(foods()[1].toJson());
    expect((f.subCategoryId, f.subCategoryName), ('s1', 'Thin Crust'));
  });

  test('malformed or missing sections are safe', () {
    expect(CatalogRemoteDataSource.flattenMenuSections(null), isEmpty);
  });
}
