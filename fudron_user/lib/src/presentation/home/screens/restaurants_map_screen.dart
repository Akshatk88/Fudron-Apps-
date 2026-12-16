import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/utils/map_styles.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../di/location_providers.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/smart_image.dart';
import '../../common_widgets/restaurant_closed_overlay.dart';
import '../../navigation/route_names.dart';
import '../widgets/restaurant_map_pins.dart';

/// Full-screen map of the home feed's restaurants.
class RestaurantsMapScreen extends ConsumerStatefulWidget {
  const RestaurantsMapScreen({super.key, required this.restaurants});

  final List<RestaurantModel> restaurants;

  @override
  ConsumerState<RestaurantsMapScreen> createState() =>
      _RestaurantsMapScreenState();
}

class _RestaurantsMapScreenState extends ConsumerState<RestaurantsMapScreen> {
  GoogleMapController? _controller;
  RestaurantModel? _selected;

  List<RestaurantModel> get _mapped => widget.restaurants
      .where((r) => r.latitude != null && r.longitude != null)
      .toList();

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _recenter(LatLng target) async {
    Haptics.light();
    await _controller?.animateCamera(CameraUpdate.newLatLngZoom(target, 14));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userLatLngProvider).value;
    final pins = ref.watch(restaurantMapPinsProvider).value;
    final mapped = _mapped;
    final photoPins = watchRestaurantPins(ref, mapped);
    final userPos = user != null ? LatLng(user.lat, user.lng) : null;
    final systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final center =
        userPos ??
        (mapped.isNotEmpty
            ? LatLng(mapped.first.latitude!, mapped.first.longitude!)
            : null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.homeRestaurantsNearYouTitle,
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
        ),
      ),
      body: center == null
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(24.r),
                child: Text(
                  context.l10n.homeNoRestaurantLocations,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
              ),
            )
          : Stack(
              children: [
                GoogleMap(
                  style: MapStyles.mutedGrey,
                  // Lifts the Google logo and legal text above the system bar
                  // too, so they are not hidden underneath it.
                  padding: EdgeInsets.only(bottom: systemBottom),
                  initialCameraPosition: CameraPosition(
                    target: center,
                    zoom: 13.5,
                  ),
                  onMapCreated: (c) => _controller = c,
                  onTap: (_) => setState(() => _selected = null),
                  markers: {
                    // A pin appears once its artwork is drawn, never as the
                    // generic Google balloon in the meantime.
                    for (final r in mapped)
                      if ((photoPins[r.id] ?? pins?.restaurant)
                          case final icon?)
                        Marker(
                          markerId: MarkerId(r.id),
                          position: LatLng(r.latitude!, r.longitude!),
                          anchor: const Offset(0.5, 1),
                          icon: icon,
                          infoWindow: InfoWindow(title: r.name),
                          onTap: () {
                            Haptics.light();
                            setState(() => _selected = r);
                          },
                        ),
                    if (userPos != null && pins != null)
                      Marker(
                        markerId: const MarkerId('me'),
                        position: userPos,
                        anchor: const Offset(0.5, 0.5),
                        icon: pins.me,
                        zIndexInt: 1,
                      ),
                  },
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
                Positioned(
                  left: 16.w,
                  right: 16.w,
                  bottom: systemBottom + 16.h,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (userPos != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FloatingActionButton.small(
                            heroTag: 'map-recenter',
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.textPrimaryLight,
                            onPressed: () => _recenter(userPos),
                            child: const Icon(Icons.my_location_rounded),
                          ),
                        ),
                      if (_selected != null) ...[
                        SizedBox(height: 12.h),
                        _SelectedRestaurantCard(restaurant: _selected!),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _SelectedRestaurantCard extends StatelessWidget {
  const _SelectedRestaurantCard({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final meta = [
      if (r.distanceKm > 0) '${r.distanceKm.toStringAsFixed(1)} km',
      if (r.isOpen && r.deliveryTime.isNotEmpty) r.deliveryTime,
    ].join(' • ');

    return Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: () {
          Haptics.light();
          context.push(RouteNames.restaurantDetail, extra: r);
        },
        child: Padding(
          padding: EdgeInsets.all(10.r),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: ClosedImage.forRestaurant(
                  restaurant: r,
                  child: SmartImage(
                    url: r.imageUrl,
                    category: ImageCategory.restaurant,
                    width: 84.w,
                    height: 84.w,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: RestaurantClosedStyle.nameColor(
                          r.isOpen,
                          false,
                          AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    if (r.tags.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        r.tags.take(2).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                    if (!r.isOpen) ...[
                      SizedBox(height: 4.h),
                      ClosedStatusLine(restaurant: r),
                    ],
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        if (r.rating > 0) ...[
                          _RatingChip(rating: r.rating),
                          SizedBox(width: 8.w),
                        ],
                        Flexible(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.neutral600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
                size: 24.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: Colors.white, size: 12.sp),
          SizedBox(width: 2.w),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
