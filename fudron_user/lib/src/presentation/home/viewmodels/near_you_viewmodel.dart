import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/datasources/catalog_remote_datasource.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../di/catalog_providers.dart';
import '../../../di/location_providers.dart';
import '../../address/viewmodels/address_viewmodel.dart';
import '../../../platform/location/location_service.dart';

class NearYouState {
  final AsyncValue<List<RestaurantModel>> restaurants;
  final UserLocationResult? location;

  const NearYouState({required this.restaurants, this.location});

  NearYouState copyWith({
    AsyncValue<List<RestaurantModel>>? restaurants,
    UserLocationResult? location,
  }) {
    return NearYouState(
      restaurants: restaurants ?? this.restaurants,
      location: location ?? this.location,
    );
  }
}

final nearYouViewModelProvider =
    NotifierProvider<NearYouViewModel, NearYouState>(() {
      return NearYouViewModel();
    });

class NearYouViewModel extends Notifier<NearYouState> {
  late final LocationService _locationService;
  late final CatalogRemoteDataSource _catalogDataSource;

  @override
  NearYouState build() {
    _locationService = ref.watch(locationServiceProvider);
    _catalogDataSource = ref.watch(catalogRemoteDataSourceProvider);
    Future.microtask(() => loadNearbyRestaurants());
    return const NearYouState(restaurants: AsyncValue.loading());
  }

  Future<void> loadNearbyRestaurants({bool isRefresh = false}) async {
    if (!isRefresh) {
      state = state.copyWith(restaurants: const AsyncValue.loading());
    }

    try {
      // 1.
      final locResult = await _locationService.getCurrentLocationAndAddress();
      double? lat = locResult.latitude;
      double? lng = locResult.longitude;

      // 2.
      if (lat == null || lng == null) {
        final addresses = ref.read(addressViewModelProvider.notifier);
        if (ref.read(addressViewModelProvider).isEmpty) {
          await addresses.load();
        }
        final saved = addresses.defaultAddress;
        if (saved?.latitude != null && saved?.longitude != null) {
          lat = saved!.latitude;
          lng = saved.longitude;
        }
      }

      // 3.
      final list = await _catalogDataSource.getRestaurants(
        lat: lat,
        lng: lng,
        limit: 50,
      );

      // Filter list to valid restaurants
      state = state.copyWith(
        restaurants: AsyncValue.data(list),
        location: locResult,
      );
    } catch (e, st) {
      state = state.copyWith(restaurants: AsyncValue.error(e, st));
    }
  }
}
