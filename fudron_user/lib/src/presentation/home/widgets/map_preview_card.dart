import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../di/location_providers.dart';
import '../../branding/app_colors.dart';
import '../../navigation/route_names.dart';
import '../../../core/utils/map_styles.dart';
import 'mockup_scale.dart';
import 'restaurant_map_pins.dart';

/// Home-feed teaser for the restaurants map: a non-interactive map of the
/// nearby restaurants behind a short pitch and an "Open Map View" button.
class MapPreviewCard extends ConsumerWidget {
  const MapPreviewCard({super.key, required this.restaurants});

  final List<RestaurantModel> restaurants;

  static const double _cardHeightMk = 244;

  /// The point the map is framed around: the user, or — with no location — the
  /// middle of where the restaurants are.
  static LatLng _anchorOf(
    ({double lat, double lng})? user,
    List<RestaurantModel> mapped,
  ) {
    if (user != null) return LatLng(user.lat, user.lng);
    double median(List<double> v) {
      final s = [...v]..sort();
      return s[s.length ~/ 2];
    }

    return LatLng(
      median([for (final r in mapped) r.latitude!]),
      median([for (final r in mapped) r.longitude!]),
    );
  }

  /// A camera that shows [anchor] and the restaurants closest to it, inside the
  /// part of the card the text does not cover (the right ~half).
  static CameraPosition _frame(
    BuildContext context,
    LatLng anchor,
    List<RestaurantModel> mapped,
  ) {
    final cosA = math.cos(anchor.latitude * math.pi / 180);
    double dist2(RestaurantModel r) {
      final dy = r.latitude! - anchor.latitude;
      final dx = (r.longitude! - anchor.longitude) * cosA;
      return dx * dx + dy * dy;
    }

    final nearest = [...mapped]..sort((a, b) => dist2(a).compareTo(dist2(b)));

    var minLat = anchor.latitude, maxLat = anchor.latitude;
    var minLng = anchor.longitude, maxLng = anchor.longitude;
    for (final r in nearest.take(4)) {
      minLat = math.min(minLat, r.latitude!);
      maxLat = math.max(maxLat, r.latitude!);
      minLng = math.min(minLng, r.longitude!);
      maxLng = math.max(maxLng, r.longitude!);
    }
    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;

    final cardW = MediaQuery.sizeOf(context).width - 2 * 15.mk;
    final cardH = _cardHeightMk.mk;
    // Room for the pins: the right ~46% of the card, a bit under its middle,
    // clear of the "nearby" chip and the locate button.
    final viewW = cardW * 0.46;
    final viewH = cardH * 0.58;

    final cosC = math.cos(centerLat * math.pi / 180);
    final lngSpan = math.max(maxLng - minLng, 0.002);
    final latSpan = math.max(maxLat - minLat, 0.002);
    double log2(double x) => math.log(x) / math.ln2;
    final zoom = math
        .min(
          log2(360 * viewW / (256 * lngSpan)),
          log2(360 * viewH * cosC / (256 * latSpan)),
        )
        .clamp(10.0, 15.0)
        .toDouble();

    final degPerDp = 360 / (256 * math.pow(2, zoom));
    return CameraPosition(
      target: LatLng(
        centerLat + cardH * 0.06 * degPerDp * cosC,
        centerLng - cardW * 0.215 * degPerDp,
      ),
      zoom: zoom,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(userLatLngProvider).value;
    final pins = ref.watch(restaurantMapPinsProvider).value;
    final mapped = restaurants
        .where((r) => r.latitude != null && r.longitude != null)
        .toList();
    final photoPins = watchRestaurantPins(ref, mapped);

    final LatLng? anchor = (user != null || mapped.isNotEmpty)
        ? _anchorOf(user, mapped)
        : null;
    final camera = anchor == null ? null : _frame(context, anchor, mapped);

    void open() {
      Haptics.light();
      context.push(RouteNames.restaurantsMap, extra: restaurants);
    }

    final cardColor = isDark ? AppColors.cardDark : Colors.white;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 15.mk),
      child: GestureDetector(
        onTap: open,
        child: Container(
          height: _cardHeightMk.mk,
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16.mk),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppColors.shadow1,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15.mk),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (camera != null)
                  IgnorePointer(
                    child: GoogleMap(
                      key: ValueKey(
                        '${camera.target.latitude.toStringAsFixed(4)},'
                        '${camera.target.longitude.toStringAsFixed(4)},'
                        '${camera.zoom.toStringAsFixed(2)}'
                        ',${photoPins.length}',
                      ),
                      liteModeEnabled: true,
                      style: MapStyles.mutedGrey,
                      initialCameraPosition: camera,
                      markers: {
                        for (final r in mapped)
                          if ((photoPins[r.id] ?? pins?.restaurant)
                              case final icon?)
                            Marker(
                              markerId: MarkerId(r.id),
                              position: LatLng(r.latitude!, r.longitude!),
                              anchor: const Offset(0.5, 1),
                              icon: icon,
                            ),
                        if (user != null && pins != null)
                          Marker(
                            markerId: const MarkerId('me'),
                            position: LatLng(user.lat, user.lng),
                            anchor: const Offset(0.5, 0.5),
                            icon: pins.me,
                          ),
                      },
                      myLocationEnabled: false,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      compassEnabled: false,
                    ),
                  )
                else
                  Container(
                    color: isDark
                        ? AppColors.surfaceDark
                        : AppColors.primaryTint,
                  ),
                // Fades the map out under the text on the left.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        cardColor,
                        cardColor.withValues(alpha: 0.92),
                        cardColor.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.5, 0.74],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(19.mk, 26.mk, 19.mk, 0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.homeFindRestaurantsOnMap,
                          style: TextStyle(
                            fontSize: 24.mkSp,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                          ),
                        ),
                        SizedBox(height: 10.mk),
                        SizedBox(
                          width: 255.mk,
                          child: Text(
                            context.l10n.homeMapCardSubtitle,
                            style: TextStyle(
                              fontSize: 16.mkSp,
                              height: 1.35,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.neutral600,
                            ),
                          ),
                        ),
                        SizedBox(height: 20.mk),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.mk,
                            vertical: 12.mk,
                          ),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(22.mk),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                color: AppColors.primary,
                                size: 22.mk,
                              ),
                              SizedBox(width: 10.mk),
                              Text(
                                context.l10n.homeOpenMapView,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 18.mkSp,
                                  height: 1.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 8.mk),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primary,
                                size: 20.mk,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (camera != null)
                  Positioned(
                    right: 9.mk,
                    bottom: 14.mk,
                    child: Container(
                      width: 54.mk,
                      height: 54.mk,
                      decoration: BoxDecoration(
                        color: cardColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.shadow1,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.my_location_rounded,
                        size: 30.mk,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                if (mapped.isNotEmpty)
                  Positioned(
                    top: 11.mk,
                    right: 12.mk,
                    child: Container(
                      // Flutter can't round a border whose sides differ, so the
                      // brand accent is a coloured strip clipped inside.
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(6.mk),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.shadow1,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: IntrinsicHeight(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(width: 3, color: AppColors.primary),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.mk,
                                vertical: 6.mk,
                              ),
                              child: Text(
                                context.l10n.homeNearbyRestaurantsCount(
                                  mapped.length,
                                ),
                                style: TextStyle(
                                  fontSize: 13.mkSp,
                                  height: 1.25,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
