import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../platform/location/location_service.dart';
import '../presentation/location/delivery_location.dart';
import '../presentation/location/live_location_viewmodel.dart';
import '../presentation/address/viewmodels/address_viewmodel.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Where the user is, for anything that only needs coordinates.
///
/// This never waits on or asks for live GPS itself — that can prompt for
/// permission and block for seconds, far too heavy for decorating a screen with
/// a distance. [liveLocationProvider] owns the permission and the fix; this
/// only *uses* the fix if it has already arrived, and recomputes when it does.
/// Until then the chain is last-known fix, then the saved delivery address —
/// which for a delivery app is arguably the better origin anyway, since it is
/// where the food is actually going.
///
/// Null when none is available; callers must treat distance as unknown
/// rather than showing 0.
final userLatLngProvider = FutureProvider<({double lat, double lng})?>((
  ref,
) async {
  // The chosen delivery location (a picked saved address, else the live fix).
  // Watched, so distances and the map re-frame when it changes or lands.
  final here = ref.watch(deliveryLatLngProvider);
  if (here != null) return here;

  // Hard time budget. Callers await this before fetching restaurants, so
  // anything that stalls here stalls the whole list behind skeletons — which is
  // what happened when the address fetch sat on a 401 while logged out.
  // Distance is decoration; the menu is not. Never block the list on it.
  try {
    return await _resolveLatLng(ref).timeout(const Duration(seconds: 3));
  } catch (_) {
    return null;
  }
});

Future<({double lat, double lng})?> _resolveLatLng(Ref ref) async {
  final here = await ref.read(locationServiceProvider).lastKnownLatLng();
  if (here != null) return here;

  // AddressViewModel.build() returns an empty list and loads in the background,
  // so defaultAddress is null until that lands.
  final addresses = ref.read(addressViewModelProvider.notifier);
  if (ref.read(addressViewModelProvider).isEmpty) {
    await addresses.load();
  }
  final saved = addresses.defaultAddress;
  final lat = saved?.latitude;
  final lng = saved?.longitude;
  return (lat != null && lng != null) ? (lat: lat, lng: lng) : null;
}
