import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../address/viewmodels/address_viewmodel.dart';
import 'live_location_viewmodel.dart';

/// Which location food is being ordered *to* on the home screen.
enum DeliveryLocationSource {
  /// Wherever the phone is right now (the live GPS fix).
  live,

  /// The saved address the user picked in the address sheet.
  saved,
}

/// The user's choice between their live location and a saved address.
final deliveryLocationSourceProvider =
    NotifierProvider<DeliveryLocationSourceNotifier, DeliveryLocationSource>(
      DeliveryLocationSourceNotifier.new,
    );

class DeliveryLocationSourceNotifier extends Notifier<DeliveryLocationSource> {
  static const _key = 'delivery_location_source';

  @override
  DeliveryLocationSource build() {
    unawaited(_load());
    return DeliveryLocationSource.live;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_key) == 'saved') {
        state = DeliveryLocationSource.saved;
      }
    } catch (_) {
      // Falls back to live, which is a safe default.
    }
  }

  Future<void> set(DeliveryLocationSource source) async {
    state = source;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        source == DeliveryLocationSource.saved ? 'saved' : 'live',
      );
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}

/// The coordinates the home screen should be scoped to.
final deliveryLatLngProvider = Provider<({double lat, double lng})?>((ref) {
  final source = ref.watch(deliveryLocationSourceProvider);
  if (source == DeliveryLocationSource.saved) {
    final addresses = ref.watch(addressViewModelProvider);
    for (final a in addresses) {
      if (a.isDefault && a.latitude != null && a.longitude != null) {
        return (lat: a.latitude!, lng: a.longitude!);
      }
    }
  }
  return ref.watch(liveLocationProvider.select((s) => s.latLng));
});

/// [deliveryLatLngProvider] on a ~1 km grid, so listeners react to a different
/// area and not to GPS jitter.
final deliveryCellProvider = Provider<String?>((ref) {
  final p = ref.watch(deliveryLatLngProvider);
  if (p == null) return null;
  return '${p.lat.toStringAsFixed(2)},${p.lng.toStringAsFixed(2)}';
});
