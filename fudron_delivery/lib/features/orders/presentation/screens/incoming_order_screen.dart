import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/features/orders/presentation/widgets/incoming_order_bottom_sheet.dart';
import 'package:food_user_application/features/orders/presentation/widgets/decline_reason_sheet.dart';
import 'package:food_user_application/core/router/app_router.dart'
    show rootNavigatorKey;
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:food_user_application/core/error/result.dart';
import 'package:food_user_application/core/constants/map_styles.dart';
import 'package:food_user_application/core/services/haptic_service.dart';
import 'package:food_user_application/core/services/location_service.dart';
import 'package:food_user_application/core/utils/rider_marker.dart';
import 'package:food_user_application/core/services/sound_service.dart';
import 'package:food_user_application/core/utils/polyline_decoder.dart';
import 'package:food_user_application/features/auth/application/auth_controller.dart';
import 'package:food_user_application/features/auth/application/auth_state.dart';
import 'package:food_user_application/features/orders/application/incoming_order_controller.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';
import 'package:food_user_application/features/orders/data/orders_repository.dart';
import 'package:food_user_application/features/settings/application/business_settings_controller.dart';

/// Full-screen, Rapido/Uber-style incoming-order alert.
class IncomingOrderScreen extends ConsumerStatefulWidget {
  const IncomingOrderScreen({super.key, required this.order});

  final DeliveryOrder order;

  @override
  ConsumerState<IncomingOrderScreen> createState() =>
      _IncomingOrderScreenState();
}

class _IncomingOrderScreenState extends ConsumerState<IncomingOrderScreen> {
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(45);
  Timer? _timer;
  bool _resolving = false;
  bool _pickingReason = false;

  GoogleMapController? _mapController;
  List<LatLng> _routePoints = [];
  double? _etaMins;
  bool _boundsFitted = false;

  BitmapDescriptor? _bikeMarkerIcon;
  StreamSubscription<Position>? _positionSub;
  bool _routeFetchInFlight = false;
  bool _cameraCentered = false;

  @override
  void initState() {
    super.initState();
    HapticService.light();
    SoundService.playRingtone(
      source: 'IncomingOrderScreen',
      owner: widget.order.id,
    );

    final deadline = widget.order.acceptanceDeadlineAt;
    // The server's own offer time (`offerTimeoutSec`, 10-180 s).
    _secondsLeft.value = deadline != null
        ? deadline.difference(DateTime.now()).inSeconds.clamp(0, 180)
        : 45;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsLeft.value <= 1) {
        timer.cancel();
        _expire();
        return;
      }
      _secondsLeft.value--;
    });

    _loadMarkerIcon();
    _fetchRoute();
    _positionSub = ref
        .read(locationServiceProvider)
        .positionStream
        .listen(_onPositionUpdate);
  }

  Future<void> _loadMarkerIcon() async {
    try {
      final icon = await RiderMarker.load();
      if (!mounted) return;
      setState(() => _bikeMarkerIcon = icon);
    } catch (_) {
      // Falls back to the native "my location" blue dot.
    }
  }

  void _onPositionUpdate(Position pos) {
    if (_routePoints.isEmpty && !_routeFetchInFlight) _fetchRoute();
    if (!_boundsFitted && !_cameraCentered && _mapController != null) {
      _cameraCentered = true;
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(LatLng(pos.latitude, pos.longitude)),
      );
    }
  }

  Future<void> _fetchRoute() async {
    final pos = ref.read(locationServiceProvider).lastPosition;
    if (pos == null) return;
    _routeFetchInFlight = true;
    final result = await ref
        .read(ordersRepositoryProvider)
        .getRoute(
          widget.order.id,
          lat: pos.latitude,
          lng: pos.longitude,
          target: 'restaurant',
          destination: widget.order.restaurant.location,
        );
    _routeFetchInFlight = false;
    if (!mounted) return;
    result.when(
      success: (data) {
        final encoded = data['polyline'] as String?;
        var points = (encoded != null && encoded.isNotEmpty)
            ? decodePolyline(encoded)
            : <LatLng>[];
        final dest = widget.order.restaurant.location;
        if (points.isEmpty && dest != null) {
          points = [
            LatLng(pos.latitude, pos.longitude),
            LatLng(dest.lat, dest.lng),
          ];
        }
        setState(() {
          _routePoints = points;
          _etaMins = (data['durationMins'] as num?)?.toDouble();
        });
        _fitBoundsIfReady();
      },
      failure: (_) {},
    );
  }

  void _fitBoundsIfReady() {
    if (_boundsFitted || _routePoints.isEmpty || _mapController == null) return;
    _boundsFitted = true;
    double minLat = _routePoints.first.latitude;
    double maxLat = _routePoints.first.latitude;
    double minLng = _routePoints.first.longitude;
    double maxLng = _routePoints.first.longitude;
    for (final p in _routePoints) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        90,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    _secondsLeft.dispose();
    SoundService.stopRingtone(
      source: 'IncomingOrderScreen.dispose',
      owner: widget.order.id,
    );
    super.dispose();
  }

  Future<void> _accept() async {
    if (_resolving) return;
    _resolving = true;
    _timer?.cancel();
    SoundService.stopRingtone(
      source: 'IncomingOrderScreen.accept',
      owner: widget.order.id,
    );
    await ref.read(incomingOrderControllerProvider.notifier).accept();
  }

  /// Asks for a reason first.
  Future<void> _decline() async {
    if (_resolving || _pickingReason) return;
    _pickingReason = true;
    SoundService.stopRingtone(
      source: 'IncomingOrderScreen.decline',
      owner: widget.order.id,
    );

    // This screen is laid over the router's Navigator, not inside it, so the
    // sheet is opened on the router's own context.
    final navContext = rootNavigatorKey.currentContext;
    String? reason;
    if (navContext != null && navContext.mounted) {
      reason = await showDeclineReasonSheet(navContext);
    }
    _pickingReason = false;
    if (!mounted || reason == null || _resolving) return;

    _resolving = true;
    _timer?.cancel();
    await ref
        .read(incomingOrderControllerProvider.notifier)
        .decline(reason: reason);
  }

  Future<void> _expire() async {
    if (_resolving) return;
    _resolving = true;
    // The offer ran out while the reason sheet was open: close it with the
    // offer.
    if (_pickingReason) rootNavigatorKey.currentState?.maybePop();
    SoundService.stopRingtone(
      source: 'IncomingOrderScreen.expire',
      owner: widget.order.id,
    );
    await ref.read(incomingOrderControllerProvider.notifier).expire();
  }

  Widget _buildMap() {
    return StreamBuilder<Position>(
      stream: ref.read(locationServiceProvider).positionStream,
      initialData: ref.read(locationServiceProvider).lastPosition,
      builder: (context, snapshot) {
        final pos = snapshot.data;
        final initialTarget = pos != null
            ? LatLng(pos.latitude, pos.longitude)
            : (_routePoints.isNotEmpty
                  ? _routePoints.first
                  : const LatLng(0, 0));

        final authState = ref.read(authControllerProvider);
        final isBike =
            authState is AuthAuthenticated &&
            RiderMarker.usesBike(authState.user.vehicleType);
        final useCustomMarker = isBike && _bikeMarkerIcon != null;

        return GoogleMap(
          onMapCreated: (controller) {
            _mapController = controller;
            _fitBoundsIfReady();
          },
          initialCameraPosition: CameraPosition(
            target: initialTarget,
            zoom: 15,
          ),
          markers: {
            if (useCustomMarker && pos != null)
              Marker(
                markerId: const MarkerId('delivery_partner'),
                position: LatLng(pos.latitude, pos.longitude),
                icon: _bikeMarkerIcon!,
                anchor: const Offset(0.5, 0.5),
                rotation: RiderMarker.rotationFor(pos.heading),
                flat: true,
                zIndexInt: 2,
              ),
            if (_routePoints.isNotEmpty)
              Marker(
                markerId: const MarkerId('restaurant'),
                position: _routePoints.last,
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange,
                ),
              ),
          },
          polylines: {
            if (_routePoints.length > 1)
              Polyline(
                polylineId: const PolylineId('pickup_route'),
                points: _routePoints,
                color: Theme.of(context).primaryColor,
                width: 5,
              ),
          },
          myLocationEnabled: !useCustomMarker,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          compassEnabled: false,
          mapToolbarEnabled: false,
          style: MapStyles.mutedGrey,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final showEarning = ref.watch(
      businessSettingsControllerProvider.select((s) => s.showEarning),
    );

    final etaLabel = _etaMins != null
        ? '${_etaMins!.round()} mins away'
        : (order.tripDurationMins != null
              ? '${order.tripDurationMins!.toStringAsFixed(0)} mins away'
              : null);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(child: _buildMap()),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.only(top: 12.h, right: 16.w, left: 16.w),
                child: Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: _decline,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.black87,
                          ),
                          SizedBox(width: 6.w),
                          ValueListenableBuilder<int>(
                            valueListenable: _secondsLeft,
                            builder: (context, seconds, _) => Text(
                              'Deny · ${seconds}s',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                bottom: false,
                // Leaves room for the Deny pill at the top and keeps the card a
                // sensible width on tablets; the card scrolls inside.
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight:
                        MediaQuery.sizeOf(context).height -
                        MediaQuery.paddingOf(context).top -
                        64.h,
                  ),
                  child: IncomingOrderBottomSheet(
                    order: order,
                    secondsLeft: _secondsLeft,
                    onAccept: _accept,
                    onReject: _decline,
                    showEarning: showEarning,
                    etaLabel: etaLabel,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
