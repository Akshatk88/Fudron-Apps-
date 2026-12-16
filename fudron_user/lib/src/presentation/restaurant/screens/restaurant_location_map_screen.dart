import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/map_styles.dart';
import '../../../data/models/restaurant_model.dart';
import '../../branding/app_colors.dart';
import '../../home/widgets/restaurant_map_pins.dart';

/// Full-screen, in-app map of one restaurant: just its pin on a map the user
/// can pan and zoom.
class RestaurantLocationMapScreen extends ConsumerStatefulWidget {
  const RestaurantLocationMapScreen({super.key, required this.restaurant});

  final RestaurantModel restaurant;

  static Future<void> open(BuildContext context, RestaurantModel restaurant) {
    if (restaurant.latitude == null || restaurant.longitude == null) {
      return Future.value();
    }
    Haptics.light();
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantLocationMapScreen(restaurant: restaurant),
      ),
    );
  }

  @override
  ConsumerState<RestaurantLocationMapScreen> createState() =>
      _RestaurantLocationMapScreenState();
}

class _RestaurantLocationMapScreenState
    extends ConsumerState<RestaurantLocationMapScreen> {
  static const double _zoom = 16;
  GoogleMapController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    final position = LatLng(r.latitude!, r.longitude!);
    final pins = ref.watch(restaurantMapPinsProvider).value;
    final icon =
        ref.watch(restaurantPhotoPinProvider(restaurantPinKey(r))).value ??
        pins?.restaurant;
    final systemBottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          r.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          GoogleMap(
            style: MapStyles.mutedGrey,
            padding: EdgeInsets.only(bottom: systemBottom),
            initialCameraPosition: CameraPosition(
              target: position,
              zoom: _zoom,
            ),
            onMapCreated: (c) => _controller = c,
            markers: {
              if (icon != null)
                Marker(
                  markerId: MarkerId(r.id),
                  position: position,
                  anchor: const Offset(0.5, 1),
                  icon: icon,
                  infoWindow: InfoWindow(title: r.name),
                ),
            },
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            // Keeps the native "open in Google Maps" shortcuts off the map.
            mapToolbarEnabled: false,
            compassEnabled: false,
          ),
          Positioned(
            right: 16,
            bottom: systemBottom + 16,
            child: FloatingActionButton.small(
              heroTag: 'restaurant-location-recenter',
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              onPressed: () {
                Haptics.light();
                _controller?.animateCamera(
                  CameraUpdate.newLatLngZoom(position, _zoom),
                );
              },
              child: const Icon(Icons.storefront_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
