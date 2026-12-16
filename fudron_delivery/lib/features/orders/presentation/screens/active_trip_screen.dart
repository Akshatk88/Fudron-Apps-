import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/core/router/app_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:food_user_application/core/utils/safe_map_camera.dart';
import 'package:confetti/confetti.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:food_user_application/core/error/result.dart';
import 'package:food_user_application/core/services/haptic_service.dart';
import 'package:food_user_application/core/services/app_messenger.dart';
import 'package:food_user_application/features/orders/presentation/widgets/restaurant_status_chip.dart';
import 'package:food_user_application/core/services/location_service.dart';
import 'package:food_user_application/core/utils/rider_marker.dart';
import 'package:food_user_application/core/utils/map_launcher.dart';
import 'package:food_user_application/core/constants/app_constants.dart';
import 'package:food_user_application/core/constants/map_styles.dart';
import 'package:food_user_application/core/utils/polyline_decoder.dart';
import 'package:food_user_application/features/auth/application/auth_controller.dart';
import 'package:food_user_application/features/auth/application/auth_state.dart';
import '../widgets/otp_bottom_sheet.dart';
import 'package:food_user_application/features/orders/application/active_trip_visibility_controller.dart';
import 'package:food_user_application/features/orders/application/orders_controller.dart';
import 'package:food_user_application/features/orders/application/orders_state.dart';
import 'package:food_user_application/features/chat/presentation/widgets/order_chat_entry.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';
import 'package:food_user_application/features/orders/data/orders_repository.dart';
import 'package:food_user_application/features/orders/presentation/widgets/cancel_delivery_sheet.dart';
import 'package:food_user_application/features/orders/presentation/widgets/collect_payment_sheet.dart';
import 'package:food_user_application/features/settings/application/business_settings_controller.dart';
import 'package:food_user_application/features/support/data/support_repository.dart';

const _tripOnlineGreen = Color(0xFFF20D16); // brand red (was green)

/// Full-screen "active trip" map view, stacked over the app by [main.dart]'s
/// overlay builder whenever there is an active order and the trip hasn't been
/// minimized.
final GlobalKey<NavigatorState> _activeTripNavKey = GlobalKey<NavigatorState>();

class ActiveTripScreen extends ConsumerWidget {
  const ActiveTripScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Navigator(
      key: _activeTripNavKey,
      onGenerateRoute: (settings) =>
          MaterialPageRoute(builder: (context) => const _ActiveTripScaffold()),
    );
  }
}

class _ActiveTripScaffold extends ConsumerStatefulWidget {
  const _ActiveTripScaffold();

  @override
  ConsumerState<_ActiveTripScaffold> createState() =>
      _ActiveTripScaffoldState();
}

class _ActiveTripScaffoldState extends ConsumerState<_ActiveTripScaffold> {
  GoogleMapController? _mapController;
  List<LatLng> _routePoints = [];
  LatLng? _routeDestination;
  double? _etaMins;
  String? _routeKey;
  Timer? _routeRefreshTimer;
  BitmapDescriptor? _bikeMarkerIcon;
  BitmapDescriptor? _restaurantMarkerIcon;
  String? _restaurantMarkerUrl;
  bool _restaurantMarkerLoading = false;
  StreamSubscription<Position>? _positionSub;

  /// Route key (`orderId::target`) of the request in flight, if any.
  String? _inFlightRouteKey;
  DeliveryOrder? _lastOrder;
  double _currentHeading = 0.0;
  Position? _previousPos;
  final ConfettiController _confettiController = ConfettiController(
    duration: const Duration(seconds: 2),
  );
  final Set<String> _completingIds = {};
  final Set<String> _actionLoadingIds = {};

  static final Map<String, BitmapDescriptor> _restaurantMarkerCache = {};
  Position? _currentPos;

  /// Bumped on every GPS fix.
  final ValueNotifier<int> _fixTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMarkerIcon();
      final current = ref.read(ordersControllerProvider);
      if (current is OrdersLoaded && current.hasActiveOrder) {
        _maybeFetchRoute(current.currentOrder!);
      }
    });
    _currentPos = ref.read(locationServiceProvider).lastPosition;
    _positionSub = ref
        .read(locationServiceProvider)
        .positionStream
        .listen(_onPositionUpdate);
    if (_currentPos == null) unawaited(_resolveInitialFix());
  }

  /// The position stream is movement-gated (15 m), so right after accepting an
  /// order a rider with no cached fix got a map parked at (0,0) and no route
  /// until they rode 15 m.
  Future<void> _resolveInitialFix() async {
    final service = ref.read(locationServiceProvider);
    Position? pos;
    try {
      pos = await Geolocator.getLastKnownPosition();
      pos ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return; // No permission / no fix — the stream will fill in later.
    }
    if (!mounted) return;
    service.lastPosition ??= pos;
    final fix = service.lastPosition!;
    setState(() => _currentPos = fix);
    _mapController?.moveCamera(
      CameraUpdate.newLatLngZoom(LatLng(fix.latitude, fix.longitude), 15),
    );
    final order = _lastOrder;
    if (order != null && _routePoints.isEmpty) {
      unawaited(_fetchRoute(order, _targetFor(order)));
    }
  }

  /// Fits rider + destination once both the map and the route exist — whichever
  /// finishes last.
  void _fitCameraToRoute() {
    final controller = _mapController;
    final dest = _routeDestination;
    final pos = _currentPos ?? ref.read(locationServiceProvider).lastPosition;
    if (controller == null || dest == null || pos == null) return;
    // Map disposed mid-flight — nothing to move.
    unawaited(
      controller.animateCameraSafe(
        CameraUpdate.newLatLngBounds(
          _boundsFor(LatLng(pos.latitude, pos.longitude), dest),
          80,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _routeRefreshTimer?.cancel();
    _positionSub?.cancel();
    _fixTick.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _loadMarkerIcon() async {
    try {
      final icon = await RiderMarker.load();
      if (!mounted) return;
      setState(() => _bikeMarkerIcon = icon);
    } catch (_) {
      // Falls back to the native blue dot if the asset fails to decode.
    }
  }

  Future<void> _loadRestaurantMarkerIcon(String imageUrl) async {
    if (_restaurantMarkerCache.containsKey(imageUrl)) {
      if (_restaurantMarkerIcon != _restaurantMarkerCache[imageUrl]) {
        if (mounted) {
          setState(() {
            _restaurantMarkerIcon = _restaurantMarkerCache[imageUrl];
            _restaurantMarkerUrl = imageUrl;
          });
        }
      }
      return;
    }
    if (_restaurantMarkerUrl == imageUrl || _restaurantMarkerLoading) return;
    _restaurantMarkerLoading = true;
    try {
      final response = await Dio().get<List<int>>(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = Uint8List.fromList(response.data ?? const []);
      const photoSize = 96;
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: photoSize,
        targetHeight: photoSize,
      );
      final frame = await codec.getNextFrame();
      final markerBytes = await _framedMarkerBytes(frame.image, photoSize);
      final descriptor = BitmapDescriptor.fromBytes(markerBytes);
      _restaurantMarkerCache[imageUrl] = descriptor;
      if (!mounted) return;
      setState(() {
        _restaurantMarkerIcon = descriptor;
        _restaurantMarkerUrl = imageUrl;
      });
    } catch (e) {
      // Falls back to the default pin if the photo fails to load.
      debugPrint(
        '[ActiveTrip] restaurant marker photo failed to load ($imageUrl): $e',
      );
    } finally {
      _restaurantMarkerLoading = false;
    }
  }

  /// Draws a rounded-square framed photo with a downward pointer, mirroring the
  /// "restaurant photo pin" look used by other delivery apps.
  Future<Uint8List> _framedMarkerBytes(ui.Image image, int photoSize) async {
    const border = 6.0;
    const pointerHeight = 16.0;
    final canvasSize = photoSize + border * 2;
    final totalHeight = canvasSize + pointerHeight;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, canvasSize, totalHeight),
    );

    final frameRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, canvasSize, canvasSize),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      frameRRect.shift(const Offset(0, 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(frameRRect, Paint()..color = Colors.white);

    final photoRect = Rect.fromLTWH(
      border,
      border,
      photoSize.toDouble(),
      photoSize.toDouble(),
    );
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(photoRect, const Radius.circular(10)),
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      photoRect,
      Paint(),
    );
    canvas.restore();

    final pointer = Path()
      ..moveTo(canvasSize / 2 - 10, canvasSize)
      ..lineTo(canvasSize / 2 + 10, canvasSize)
      ..lineTo(canvasSize / 2, totalHeight)
      ..close();
    canvas.drawPath(pointer, Paint()..color = Colors.white);

    final picture = recorder.endRecording();
    final renderedImage = await picture.toImage(
      canvasSize.round(),
      totalHeight.round(),
    );
    final data = await renderedImage.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  void _onPositionUpdate(Position position) {
    _currentPos = position;
    if (_routePoints.isEmpty &&
        _inFlightRouteKey == null &&
        _lastOrder != null) {
      _fetchRoute(_lastOrder!, _targetFor(_lastOrder!));
    }

    final hasDeviceHeading =
        position.headingAccuracy >= 0 && position.heading >= 0;
    double? nextHeading;
    if (hasDeviceHeading) {
      nextHeading = position.heading;
    } else if (_previousPos != null) {
      final distance = Geolocator.distanceBetween(
        _previousPos!.latitude,
        _previousPos!.longitude,
        position.latitude,
        position.longitude,
      );
      if (distance > 2.0) {
        // update heading if moved more than 2 meters
        nextHeading = Geolocator.bearingBetween(
          _previousPos!.latitude,
          _previousPos!.longitude,
          position.latitude,
          position.longitude,
        );
      }
    }
    if (nextHeading != null && (nextHeading - _currentHeading).abs() > 3.0) {
      _currentHeading = nextHeading;
    }
    _previousPos = position;
    if (mounted) _fixTick.value++;
  }

  void _maybeFetchRoute(DeliveryOrder order) {
    _lastOrder = order;
    final target = _targetFor(order);
    if (target == 'restaurant') {
      final photo = order.restaurant.displayImage;
      debugPrint(
        '[ActiveTrip] restaurant media — cover: ${order.restaurant.coverImages}, '
        'menu: ${order.restaurant.menuImages}, profile: ${order.restaurant.profileImage}, '
        'using: $photo',
      );
      // The API returns relative paths (/uploads/...); Dio needs a host.
      final photoUrl = AppConstants.resolveMediaUrl(photo);
      if (photoUrl.isNotEmpty) {
        _loadRestaurantMarkerIcon(photoUrl);
      }
    }
    final key = '${order.id}::$target';
    if (key == _routeKey) return;
    _routeKey = key;
    _fetchRoute(order, target);

    _routeRefreshTimer?.cancel();
    _routeRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final ordersState = ref.read(ordersControllerProvider);
      if (ordersState is OrdersLoaded && ordersState.hasActiveOrder) {
        _fetchRoute(ordersState.currentOrder!, target);
      }
    });
  }

  String _targetFor(DeliveryOrder order) {
    final navigateToRestaurant =
        order.currentPhase == 'en_route_to_pickup' ||
        order.currentPhase == 'at_pickup';
    return navigateToRestaurant ? 'restaurant' : 'customer';
  }

  Future<void> _fetchRoute(DeliveryOrder order, String target) async {
    final pos = ref.read(locationServiceProvider).lastPosition;
    final key = '${order.id}::$target';
    if (pos == null || _inFlightRouteKey == key) return;
    _inFlightRouteKey = key;
    final result = await ref
        .read(ordersRepositoryProvider)
        .getRoute(
          order.id,
          lat: pos.latitude,
          lng: pos.longitude,
          target: target,
          destination: target == 'restaurant'
              ? order.restaurant.location
              : order.deliveryAddress.location,
        );
    if (_inFlightRouteKey == key) _inFlightRouteKey = null;
    if (!mounted) return;
    // The rider switched to another active order (or the phase moved on) while
    // this was in flight — don't paint a stale route.
    if (_routeKey != null && key != _routeKey) return;
    result.when(
      success: (data) {
        final destLoc = target == 'restaurant'
            ? order.restaurant.location
            : order.deliveryAddress.location;
        final destination = destLoc != null
            ? LatLng(destLoc.lat, destLoc.lng)
            : null;
        final encoded = data['polyline'] as String?;
        var points = (encoded != null && encoded.isNotEmpty)
            ? decodePolyline(encoded)
            : <LatLng>[];
        if (points.isEmpty && destination != null) {
          points = [LatLng(pos.latitude, pos.longitude), destination];
        }
        setState(() {
          _routePoints = points;
          _routeDestination = destination;
          _etaMins = (data['durationMins'] as num?)?.toDouble();
        });
        _fitCameraToRoute();
      },
      failure: (_) {},
    );
  }

  LatLngBounds _boundsFor(LatLng a, LatLng b) {
    return LatLngBounds(
      southwest: LatLng(
        a.latitude < b.latitude ? a.latitude : b.latitude,
        a.longitude < b.longitude ? a.longitude : b.longitude,
      ),
      northeast: LatLng(
        a.latitude > b.latitude ? a.latitude : b.latitude,
        a.longitude > b.longitude ? a.longitude : b.longitude,
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runAction(
    String orderId,
    Future<Result<DeliveryOrder, AppError>> Function() call,
  ) async {
    if (_actionLoadingIds.contains(orderId)) return;
    setState(() => _actionLoadingIds.add(orderId));
    final result = await call();
    if (mounted) setState(() => _actionLoadingIds.remove(orderId));
    result.when(success: (_) {}, failure: (error) => _showSnack(error.message));
  }

  ({String label, IconData icon, Future<void> Function() action})? _actionFor(
    DeliveryOrder order,
  ) {
    final controller = ref.read(ordersControllerProvider.notifier);
    switch (order.currentPhase) {
      case 'en_route_to_pickup':
        return (
          label: 'Reached pickup',
          icon: Icons.storefront_outlined,
          action: () =>
              _runAction(order.id, () => controller.reachedPickup(order.id)),
        );
      case 'at_pickup':
        return (
          label: 'Confirm pickup',
          icon: Icons.check_circle_outline,
          action: () =>
              _runAction(order.id, () => controller.confirmPickup(order.id)),
        );
      case 'en_route_to_delivery':
        return (
          label: 'Reached drop',
          icon: Icons.flag_outlined,
          action: () =>
              _runAction(order.id, () => controller.reachedDrop(order.id)),
        );
      case 'at_drop':
        if (order.dropOtpRequired && !order.dropOtpVerified) {
          return (
            label: 'Verify OTP',
            icon: Icons.verified_user_outlined,
            action: () => _promptDropOtp(order),
          );
        }
        if (!order.isPaid) {
          return (
            label: 'Collect payment',
            icon: Icons.payments_outlined,
            action: () => _showCollectPaymentSheet(order),
          );
        }
        return (
          label: 'Complete delivery',
          icon: Icons.done_all_rounded,
          action: () => _completeDelivery(order),
        );
      default:
        return null;
    }
  }

  Future<void> _completeDelivery(DeliveryOrder order) async {
    if (!mounted || _completingIds.contains(order.id)) return;
    setState(() => _completingIds.add(order.id));

    _confettiController.play();
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    final result = await ref
        .read(ordersControllerProvider.notifier)
        .completeOrder(order.id);
    result.when(
      success: (_) => _afterDelivered(order.id),
      failure: (error) {
        _showSnack(error.message);
        if (mounted) setState(() => _completingIds.remove(order.id));
      },
    );
  }

  void _afterDelivered(String deliveredId) {
    final took = ref.read(ordersControllerProvider.notifier).lastDeliveredLabel;
    final ordersState = ref.read(ordersControllerProvider);
    if (ordersState is OrdersLoaded && ordersState.hasActiveOrder) {
      if (mounted) setState(() => _completingIds.remove(deliveredId));
      final next = ordersState.currentOrder!;
      _showSnack('${took ?? 'Delivered'}. Next: order #${next.orderCode}');
      return;
    }
    // Shown over Home after the trip screen closes.
    showAppMessage(
      took == null ? 'Order completed' : 'Order completed · $took',
      duration: const Duration(seconds: 5),
    );
    ref.read(activeTripVisibilityControllerProvider.notifier).hide();
    ref.read(goRouterProvider).go('/main');
  }

  /// Rider cancels the accepted delivery on screen (admin-permitted, before
  /// pickup).
  Future<void> _cancelDelivery(DeliveryOrder order) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final cancelled = await showCancelDeliverySheet(context, order);
    if (cancelled != true) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Order cancelled. It will be assigned to another rider.'),
      ),
    );
    final ordersState = container.read(ordersControllerProvider);
    if (ordersState is OrdersLoaded && ordersState.hasActiveOrder) return;
    container.read(activeTripVisibilityControllerProvider.notifier).hide();
    container.read(goRouterProvider).go('/main');
  }

  Future<void> _promptDropOtp(DeliveryOrder order) async {
    final controller = ref.read(ordersControllerProvider.notifier);
    final otp = await showOtpBottomSheet(
      context,
      customerName: order.customerName,
    );
    if (otp == null || otp.length != 4) return;
    final result = await controller.verifyDropOtp(order.id, otp);
    result.when(
      success: (updatedOrder) async {
        if (!updatedOrder.isPaid) {
          if (mounted) await _showCollectPaymentSheet(updatedOrder);
          return;
        }
        if (!mounted || _completingIds.contains(order.id)) return;
        setState(() => _completingIds.add(order.id));

        _confettiController.play();
        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          final completeResult = await ref
              .read(ordersControllerProvider.notifier)
              .completeOrder(order.id);
          completeResult.when(
            success: (_) => _afterDelivered(order.id),
            failure: (error) {
              _showSnack(error.message);
              if (mounted) setState(() => _completingIds.remove(order.id));
            },
          );
        }
      },
      failure: (error) => _showSnack(error.message),
    );
  }

  Future<void> _showCollectPaymentSheet(DeliveryOrder order) async {
    final collected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CollectPaymentSheet(order: order),
    );
    if (collected == true && mounted) {
      await _completeDelivery(order);
    }
  }

  void _openChat(DeliveryOrder order) => openOrderChat(context, order);

  void _openRestaurantGallery(DeliveryOrder order) {
    final images = order.restaurant.allImages;
    if (images.isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _RestaurantGalleryViewer(
        images: images,
        restaurantName: order.restaurant.name,
      ),
    );
  }

  Future<void> _dial(String phone) async {
    if (phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _showEmergencyHelp() async {
    final result = await ref.read(supportRepositoryProvider).getEmergencyHelp();
    if (!mounted) return;
    result.when(
      success: (data) {
        // Unset numbers come back as '' (not null), so `??` never fell back.
        String? pick(Object? v) {
          final s = v?.toString().trim() ?? '';
          return s.isEmpty ? null : s;
        }

        final phone =
            pick(data['accidentHelpline']) ?? pick(data['medicalEmergency']);
        if (phone != null && phone.isNotEmpty) {
          _dial(phone);
        } else {
          _showSnack('No emergency contact available');
        }
      },
      failure: (error) => _showSnack(error.message),
    );
  }

  Widget _buildMap(DeliveryOrder order, bool isBike) {
    final useCustomMarker = isBike && _bikeMarkerIcon != null;
    final pos = _currentPos ?? ref.read(locationServiceProvider).lastPosition;
    final isPickupPhase = _targetFor(order) == 'restaurant';
    // Never fall back to (0,0) — that opened the map in the ocean.
    final stop = isPickupPhase
        ? order.restaurant.location
        : order.deliveryAddress.location;
    final initialTarget = pos != null
        ? LatLng(pos.latitude, pos.longitude)
        : (_routeDestination ??
              (stop != null
                  ? LatLng(stop.lat, stop.lng)
                  : const LatLng(22.7196, 75.8577)));
    final hasGalleryImages = order.restaurant.allImages.isNotEmpty;
    final useRestaurantMarker = isPickupPhase && _restaurantMarkerIcon != null;

    return GoogleMap(
      onMapCreated: (controller) {
        _mapController = controller;
        _fitCameraToRoute();
      },
      initialCameraPosition: CameraPosition(target: initialTarget, zoom: 15),
      markers: {
        if (_routeDestination != null)
          Marker(
            markerId: const MarkerId('trip_destination'),
            position: _routeDestination!,
            icon: useRestaurantMarker
                ? _restaurantMarkerIcon!
                : BitmapDescriptor.defaultMarkerWithHue(
                    isPickupPhase
                        ? BitmapDescriptor.hueOrange
                        : BitmapDescriptor.hueViolet,
                  ),
            onTap: isPickupPhase && hasGalleryImages
                ? () {
                    HapticService.light();
                    _openRestaurantGallery(order);
                  }
                : null,
          ),
        if (useCustomMarker && pos != null)
          Marker(
            markerId: const MarkerId('delivery_partner'),
            position: LatLng(pos.latitude, pos.longitude),
            icon: _bikeMarkerIcon!,
            anchor: const Offset(0.5, 0.5),
            rotation: RiderMarker.rotationFor(_currentHeading),
            flat: true,
            zIndexInt: 2,
          ),
      },
      polylines: {
        if (_routePoints.length > 1)
          Polyline(
            polylineId: const PolylineId('active_trip_route'),
            points: _routePoints,
            color: Theme.of(context).primaryColor,
            width: 5,
          ),
      },
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
      compassEnabled: false,
      mapToolbarEnabled: false,
      style: MapStyles.mutedGrey,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Offers arriving don't concern this screen; only the rider's deliveries.
    final ordersState = ref
        .watch(ordersControllerProvider.select(ActiveOrdersView.new))
        .state;

    ref.listen<OrdersState>(ordersControllerProvider, (previous, next) {
      if (next is OrdersLoaded && next.hasActiveOrder) {
        final prevOrder = previous is OrdersLoaded
            ? previous.currentOrder
            : null;
        if (prevOrder?.id != next.currentOrder!.id ||
            prevOrder?.currentPhase != next.currentOrder!.currentPhase) {
          _maybeFetchRoute(next.currentOrder!);
        }
      }
    });

    if (ordersState is! OrdersLoaded || !ordersState.hasActiveOrder) {
      return const SizedBox.shrink();
    }
    final order = ordersState.currentOrder!;
    final authState = ref.watch(authControllerProvider);
    final isBike =
        authState is AuthAuthenticated &&
        RiderMarker.usesBike(authState.user.vehicleType);

    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);
    final subTextColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
    final isPickupPhase = _targetFor(order) == 'restaurant';
    final title = isPickupPhase ? 'Reach pickup' : 'Reach drop';
    final etaLabel = _etaMins != null
        ? '${_etaMins!.round()} mins away'
        : (order.tripDurationMins != null
              ? '${order.tripDurationMins!.toStringAsFixed(0)} mins away'
              : null);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ref.read(activeTripVisibilityControllerProvider.notifier).hide();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: ValueListenableBuilder<int>(
                valueListenable: _fixTick,
                builder: (context, _, _) => _buildMap(order, isBike),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _circleIconButton(
                          Icons.menu_rounded,
                          () => ref
                              .read(
                                activeTripVisibilityControllerProvider.notifier,
                              )
                              .hide(),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24.r),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.waving_hand_rounded,
                                    color: theme.primaryColor,
                                    size: 18.sp,
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: Text(
                                      title.replaceFirst(' ', '\n'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.sp,
                                        color: Colors.black87,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        _circleIconButton(
                          Icons.report_problem_outlined,
                          _showEmergencyHelp,
                        ),
                        SizedBox(width: 4.w),
                        _circleIconButton(Icons.refresh_rounded, () {
                          ref
                              .read(ordersControllerProvider.notifier)
                              .refreshCurrent();
                          _routeKey = null;
                          _maybeFetchRoute(order);
                        }),
                        SizedBox(width: 4.w),
                        _circleIconButton(
                          Icons.call_rounded,
                          () => _dial(
                            isPickupPhase
                                ? (order.restaurant.phone ?? '')
                                : order.customerPhone,
                          ),
                        ),
                      ],
                    ),
                    if (ordersState.hasMultipleActiveOrders) ...[
                      SizedBox(height: 10.h),
                      _buildOrderSwitcher(theme, ordersState, order),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16.w,
              top:
                  MediaQuery.paddingOf(context).top +
                  (ordersState.hasMultipleActiveOrders ? 120.h : 70.h),
              child: GestureDetector(
                onTap: () {
                  HapticService.light();
                  final pos = ref.read(locationServiceProvider).lastPosition;
                  if (pos != null && _mapController != null) {
                    unawaited(
                      _mapController!.animateCameraSafe(
                        CameraUpdate.newLatLng(
                          LatLng(pos.latitude, pos.longitude),
                        ),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.my_location_rounded,
                    color: Colors.black87,
                    size: 22.sp,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: _buildBottomCard(
                  theme,
                  isDarkMode,
                  textColor,
                  subTextColor,
                  order,
                  etaLabel,
                  isPickupPhase,
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.05,
                numberOfParticles: 25,
                gravity: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One chip per delivery the rider holds; tapping focuses that order so the
  /// screen (and every status action on it) works on that order's id.
  Widget _buildOrderSwitcher(
    ThemeData theme,
    OrdersLoaded ordersState,
    DeliveryOrder focused,
  ) {
    return SizedBox(
      height: 36.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ordersState.activeOrders.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final o = ordersState.activeOrders[index];
          final selected = o.id == focused.id;
          final stage = _targetFor(o) == 'restaurant' ? 'Pickup' : 'Drop';
          return GestureDetector(
            onTap: () {
              if (selected) return;
              HapticService.light();
              ref.read(ordersControllerProvider.notifier).selectOrder(o.id);
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? theme.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(18.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '#${o.orderCode} · $stage',
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.sp,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _circleIconButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticService.light();
        onTap();
      },
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.black87, size: 18.sp),
      ),
    );
  }

  /// What the rider is carrying: order id, items, amount to take, customer and
  /// notes.
  Widget _buildOrderDetailsBlock(
    ThemeData theme,
    bool isDarkMode,
    Color textColor,
    Color? subTextColor,
    DeliveryOrder order,
    bool showEarning,
  ) {
    final itemCount = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    const maxLines = 4;
    final shown = order.items.take(maxLines).toList();
    final extra = order.items.length - shown.length;
    final payment = order.isCashOnDelivery
        ? 'Collect ₹${order.cashToCollect.toStringAsFixed(0)} (COD)'
        : 'Paid online ₹${order.total.toStringAsFixed(0)}';
    final note = (order.deliveryInstructions ?? '').trim().isNotEmpty
        ? order.deliveryInstructions!.trim()
        : (order.cookingNote ?? '').trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (order.isBeforePickup) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: RestaurantStatusChip(order: order),
            ),
            SizedBox(height: 10.h),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${order.orderCode}  •  $itemCount ${itemCount == 1 ? 'item' : 'items'}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.sp,
                    color: textColor,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  payment,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.sp,
                    color: theme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          if (shown.isNotEmpty) SizedBox(height: 8.h),
          for (final item in shown)
            Padding(
              padding: EdgeInsets.only(bottom: 3.h),
              child: Text(
                '${item.quantity} × ${item.name}${(item.variantName ?? '').isNotEmpty ? ' (${item.variantName})' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5.sp, color: subTextColor),
              ),
            ),
          if (extra > 0)
            Text(
              '+ $extra more',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: theme.primaryColor,
              ),
            ),
          SizedBox(height: 8.h),
          Text(
            'Customer: ${order.customerName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          if (note.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              'Note: $note',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontStyle: FontStyle.italic,
                color: subTextColor,
              ),
            ),
          ],
          if (showEarning && order.riderEarning > 0) ...[
            SizedBox(height: 4.h),
            Text(
              'Your earning ₹${order.riderEarning.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: Colors.green[700],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomCard(
    ThemeData theme,
    bool isDarkMode,
    Color textColor,
    Color? subTextColor,
    DeliveryOrder order,
    String? etaLabel,
    bool isPickupPhase,
  ) {
    final action = _actionFor(order);
    final isActionLoading = _actionLoadingIds.contains(order.id);
    final isCompleting = _completingIds.contains(order.id);
    final canCancelOrder = ref.watch(
      businessSettingsControllerProvider.select((s) => s.canCancelOrder),
    );
    final showCancel = canCancelOrder && order.isBeforePickup;
    final showEarning = ref.watch(
      businessSettingsControllerProvider.select((s) => s.showEarning),
    );
    final name = isPickupPhase ? order.restaurant.name : order.customerName;
    final address = isPickupPhase
        ? order.restaurant.address
        : order.deliveryAddress.fullAddress;
    final destLat = isPickupPhase
        ? order.restaurant.location?.lat
        : order.deliveryAddress.location?.lat;
    final destLng = isPickupPhase
        ? order.restaurant.location?.lng
        : order.deliveryAddress.location?.lng;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
      child: Container(
        width: double.infinity,
        // Tablets / landscape: a centered card instead of a full-width slab.
        constraints: const BoxConstraints(maxWidth: 640),
        padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 16.h),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(32.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 30,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.62,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            isPickupPhase ? 'Pick up' : 'Drop',
                            style: TextStyle(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.sp,
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Builder(
                          builder: (context) {
                            final rawImg = isPickupPhase
                                ? order.restaurant.displayImage
                                : order.customerPhoto;
                            final resolvedImg = AppConstants.resolveMediaUrl(
                              rawImg,
                            );
                            final defaultIcon = isPickupPhase
                                ? Icons.storefront_rounded
                                : Icons.person_rounded;

                            return GestureDetector(
                              onTap:
                                  isPickupPhase &&
                                      order.restaurant.allImages.isNotEmpty
                                  ? () {
                                      HapticService.light();
                                      _openRestaurantGallery(order);
                                    }
                                  : null,
                              child: ClipOval(
                                child: Container(
                                  width: 48.r,
                                  height: 48.r,
                                  color: Colors.grey[200],
                                  alignment: Alignment.center,
                                  child: resolvedImg.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: resolvedImg,
                                          fit: BoxFit.cover,
                                          width: 48.r,
                                          height: 48.r,
                                          placeholder: (_, _) => Icon(
                                            defaultIcon,
                                            color: Colors.grey[500],
                                          ),
                                          errorWidget: (_, _, _) => Icon(
                                            defaultIcon,
                                            color: Colors.grey[500],
                                          ),
                                        )
                                      : Icon(
                                          defaultIcon,
                                          color: Colors.grey[500],
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 2.h),
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16.sp,
                              color: textColor,
                            ),
                          ),
                          if (address.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: 4.h),
                              child: Text(
                                address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: subTextColor,
                                ),
                              ),
                            ),
                          if (etaLabel != null)
                            Padding(
                              padding: EdgeInsets.only(top: 6.h),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 14.sp,
                                    color: subTextColor,
                                  ),
                                  SizedBox(width: 4.w),
                                  Flexible(
                                    child: Text(
                                      etaLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        color: subTextColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (showEarning && order.riderTip > 0)
                            Padding(
                              padding: EdgeInsets.only(top: 6.h),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Text(
                                  'Tip ₹${order.riderTip.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => _dial(
                              isPickupPhase
                                  ? (order.restaurant.phone ?? '')
                                  : order.customerPhone,
                            ),
                            child: Container(
                              padding: EdgeInsets.all(10.r),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.call_outlined,
                                size: 16.sp,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                Divider(
                  height: 1,
                  color: isDarkMode ? Colors.white12 : Colors.grey[200],
                ),
                SizedBox(height: 20.h),
                _buildOrderDetailsBlock(
                  theme,
                  isDarkMode,
                  textColor,
                  subTextColor,
                  order,
                  showEarning,
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _dial(
                          isPickupPhase
                              ? (order.restaurant.phone ?? '')
                              : order.customerPhone,
                        ),
                        icon: Icon(
                          Icons.call_rounded,
                          size: 20.sp,
                          color: theme.primaryColor,
                        ),
                        label: Text(
                          'Call',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.sp,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          side: BorderSide(color: Colors.grey[200]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                        ),
                      ),
                    ),
                    if (canChatAbout(order)) ...[
                      SizedBox(width: 12.w),
                      Expanded(
                        child: OrderChatUnreadBadge(
                          orderId: order.id,
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _openChat(order),
                              icon: Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 20.sp,
                                color: theme.primaryColor,
                              ),
                              label: Text(
                                'Chat',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.sp,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                side: BorderSide(color: Colors.grey[200]!),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16.r),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    SizedBox(width: 12.w),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => MapLauncher.navigateTo(
                          lat: destLat,
                          lng: destLng,
                          address: isPickupPhase
                              ? order.restaurant.mapsQuery
                              : order.deliveryAddress.mapsQuery,
                          context: context,
                        ),
                        icon: Icon(
                          Icons.map_outlined,
                          size: 20.sp,
                          color: theme.primaryColor,
                        ),
                        label: Text(
                          'Map',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.sp,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          side: BorderSide(color: Colors.grey[200]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 54.h,
                  ),
                  child: ElevatedButton(
                    onPressed: isActionLoading || isCompleting
                        ? null
                        : () {
                            HapticService.light();
                            action?.action();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _tripOnlineGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _tripOnlineGreen.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),
                    child: isActionLoading || isCompleting
                        ? SizedBox(
                            width: 24.r,
                            height: 24.r,
                            child: const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            action?.label ?? 'Processing…',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16.sp,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                if (showCancel) ...[
                  SizedBox(height: 8.h),
                  TextButton.icon(
                    onPressed: isActionLoading || isCompleting
                        ? null
                        : () {
                            HapticService.light();
                            _cancelDelivery(order);
                          },
                    icon: Icon(
                      Icons.cancel_outlined,
                      size: 18.sp,
                      color: subTextColor,
                    ),
                    label: Text(
                      'Cancel delivery',
                      style: TextStyle(
                        color: subTextColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: showCancel ? 4.h : 16.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 14.sp,
                      color: _tripOnlineGreen,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        'Your safety is our priority',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: subTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen swipeable viewer for a restaurant's uploaded photos, opened when
/// the delivery partner taps the restaurant's map marker or avatar.
class _RestaurantGalleryViewer extends StatefulWidget {
  const _RestaurantGalleryViewer({
    required this.images,
    required this.restaurantName,
  });

  final List<String> images;
  final String restaurantName;

  @override
  State<_RestaurantGalleryViewer> createState() =>
      _RestaurantGalleryViewerState();
}

class _RestaurantGalleryViewerState extends State<_RestaurantGalleryViewer> {
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: CachedNetworkImage(
                  // Uploads are stored on the API server now (`/uploads/...`).
                  imageUrl: AppConstants.resolveMediaUrl(widget.images[i]),
                  fit: BoxFit.contain,
                  placeholder: (_, _) =>
                      const CircularProgressIndicator(color: Colors.white),
                  errorWidget: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16.r),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16.sp,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: const BoxDecoration(
                        color: Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: 32.h,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.images.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.symmetric(horizontal: 3.w),
                    width: active ? 20.w : 6.w,
                    height: 6.h,
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.white38,
                      borderRadius: BorderRadius.circular(3.r),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
