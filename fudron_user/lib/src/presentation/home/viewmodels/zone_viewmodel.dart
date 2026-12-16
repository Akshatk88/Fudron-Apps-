import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/zone_model.dart';
import '../../../di/catalog_providers.dart';
import '../../location/delivery_location.dart';
import '../../location/live_location_viewmodel.dart';

/// Detects the serviceable zone for the user's location.
final zoneViewModelProvider = AsyncNotifierProvider<ZoneViewModel, ZoneModel>(
  ZoneViewModel.new,
);

class ZoneViewModel extends AsyncNotifier<ZoneModel> {
  @override
  FutureOr<ZoneModel> build() {
    ref.watch(deliveryCellProvider);
    return _detect();
  }

  Future<ZoneModel> _detect() async {
    // Wait for the first attempt to finish rather than guessing "no location"
    // while the permission prompt is still on screen.
    await ref.read(liveLocationProvider.notifier).settled;
    final fix = ref.read(deliveryLatLngProvider);
    if (fix == null) return ZoneModel.unknown;

    final repo = ref.read(catalogRemoteDataSourceProvider);
    try {
      return await repo.detectZone(lat: fix.lat, lng: fix.lng);
    } catch (_) {
      // Zone detection must never hard-fail the app — unscoped listings are a
      // usable fallback.
      return ZoneModel.unknown;
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(await _detect());
  }
}

/// The zone id to scope catalog calls with, or null when undetected.
final currentZoneIdProvider = Provider<String?>((ref) {
  return ref.watch(zoneViewModelProvider).value?.zoneId;
});
