import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repository/restaurant_repository_impl.dart';
import '../domain/repository/restaurant_repository.dart';
import '../domain/service/restaurant_service.dart';
import '../presentation/home/viewmodels/zone_viewmodel.dart';
import 'catalog_providers.dart';
import 'location_providers.dart';

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  return RestaurantRepositoryImpl(
    ref.watch(catalogRemoteDataSourceProvider),
    () => ref.read(currentZoneIdProvider),
    () => ref.read(userLatLngProvider).value,
  );
});

final restaurantServiceProvider = Provider<RestaurantService>((ref) {
  return RestaurantService(ref.watch(restaurantRepositoryProvider));
});
