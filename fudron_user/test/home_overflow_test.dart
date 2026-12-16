import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/data/models/category_model.dart';
import 'package:food_user_application/src/data/models/restaurant_model.dart';
import 'package:food_user_application/src/presentation/home/viewmodels/cuisine_dishes_provider.dart';
import 'package:food_user_application/src/presentation/home/widgets/category_list.dart';
import 'package:food_user_application/src/presentation/home/widgets/nearby_restaurants_list.dart';
import 'package:food_user_application/src/presentation/home/widgets/popular_cuisines_list.dart';

RestaurantModel _r(int i, {String name = 'Restaurant', double rating = 0}) =>
    RestaurantModel(
      id: 'r$i',
      name: name,
      imageUrl: '',
      rating: rating,
      deliveryTime: '25-40 Mins',
      deliveryFee: 30,
      tags: const ['North Indian', 'South Indian', 'Chinese'],
      area: 'A very long area name that goes on and on',
    );

void main() {
  const sizes = <Size>[
    Size(320, 568),
    Size(360, 640),
    Size(360, 800),
    Size(411, 891),
    Size(412, 915),
    Size(600, 960),
  ];
  final restaurants = [
    _r(
      1,
      name: 'An extremely long restaurant name that must be cut',
      rating: 4.3,
    ),
    _r(2),
    _r(3, name: 'Bell Hotels', rating: 3.9),
  ];
  final categories = [
    for (var i = 0; i < 8; i++)
      CategoryModel(id: '$i', name: 'very long category name $i', imageUrl: ''),
  ];

  for (final size in sizes) {
    for (final textScale in [1.0, 1.6]) {
      testWidgets('home rails ${size.width}x${size.height} x$textScale', (
        tester,
      ) async {
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cuisineDishImagesProvider.overrideWith(
                (ref) async => <String, List<String>>{},
              ),
            ],
            child: ScreenUtilInit(
              designSize: const Size(375, 812),
              minTextAdapt: true,
              builder: (context, _) => MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        CategoryList(categories: categories),
                        NearbyRestaurantsList(restaurants: restaurants),
                        PopularCuisinesList(
                          restaurants: restaurants,
                          onSelected: (_) {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
