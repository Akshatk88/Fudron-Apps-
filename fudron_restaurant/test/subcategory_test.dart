import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/menu_categories/data/category_repository.dart';
import 'package:food_user_application/features/menu_categories/domain/category_model.dart';
import 'package:food_user_application/features/menu_categories/domain/subcategory_model.dart';
import 'package:food_user_application/features/menu_items/data/menu_repository.dart';
import 'package:food_user_application/features/menu_items/domain/menu_section_model.dart';

class _Capture implements HttpClientAdapter {
  Map<String, dynamic> body = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    body = Map<String, dynamic>.from(options.data as Map);
    return ResponseBody.fromString(
      jsonEncode({'food': {}, 'category': {}}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final capture = _Capture();
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))
    ..httpClientAdapter = capture;
  final menu = MenuRepository(dio);
  final categories = CategoryRepository(dio);

  test('inventory keeps dishes that are only in subsections', () {
    final s = MenuSectionModel.fromJson({
      'id': 'c1',
      'name': 'Pizza',
      'items': [
        {'id': 'f1', 'subCategoryId': null, 'subCategoryName': ''},
      ],
      'subsections': [
        {
          'subCategoryId': 's1',
          'name': 'Thin Crust',
          'items': [
            {
              'id': 'f2',
              'subCategoryId': 's1',
              'subCategoryName': 'Thin Crust',
            },
          ],
        },
      ],
    });
    expect(s.items.map((i) => i.id), ['f1', 'f2']);
    expect(s.items[1].subCategoryName, 'Thin Crust');
  });

  test('category parses subcategories, absent means none', () {
    final c = CategoryModel.fromJson({
      'id': 'c1',
      'subCategories': [
        {'id': 's1', 'name': 'A', 'approvalStatus': 'approved'},
        {'id': 's2', 'name': 'B', 'approvalStatus': 'pending'},
      ],
    });
    expect(c.subCategories.map((s) => s.isApproved), [true, false]);
    expect(CategoryModel.fromJson({'id': 'c2'}).subCategories, isEmpty);
  });

  test('names are trimmed and deduped ignoring case', () {
    expect(SubCategoryModel.cleanNames([' Thin ', 'thin', '', 'Deep']), [
      'Thin',
      'Deep',
    ]);
  });

  test('food update sends id; clearing also clears the name', () async {
    await menu.updateFood('f', subCategoryId: 's1');
    expect(capture.body, {'subCategoryId': 's1'});
    await menu.updateFood('f', subCategoryId: '');
    expect(capture.body, {'subCategoryId': '', 'subCategoryName': ''});
    await menu.updateFood('f', isAvailable: false);
    expect(capture.body, {'isAvailable': false});
  });

  test('food create omits an empty subcategory', () async {
    await menu.createFood(name: 'x', foodType: 'Veg', price: 1);
    expect(capture.body.containsKey('subCategoryId'), isFalse);
    await menu.createFood(
      name: 'x',
      foodType: 'Veg',
      price: 1,
      subCategoryId: 's1',
    );
    expect(capture.body['subCategoryId'], 's1');
  });

  test('category update sends names only when changed', () async {
    await categories.update('c', name: 'x');
    expect(capture.body.containsKey('subCategoryNames'), isFalse);
    await categories.update('c', subCategoryNames: []);
    expect(capture.body['subCategoryNames'], isEmpty);
  });
}
