import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/error/result.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/rider_online_service.dart';
import '../../../core/services/socket_service.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/application/auth_controller.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/application/orders_state.dart';
import '../../orders/data/models/delivery_order.dart';
import '../data/profile_repository.dart';

class AvailabilityController extends Notifier<bool> {
  late final ProfileRepository _repository;
  StreamSubscription<Position>? _positionSub;
  StreamSubscription<Map<String, dynamic>>? _forcedOfflineSub;
  Timer? _keepAliveTimer;

  /// Re-sends the rider's last position to the customers every few seconds.
  Timer? _liveLocationBeat;
  DateTime _lastPing = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  bool build() {
    _repository = ref.read(profileRepositoryProvider);
    final authState = ref.read(authControllerProvider);
    final startedOnline =
        authState is AuthAuthenticated && authState.user.isOnline;

    _forcedOfflineSub = ref.read(socketServiceProvider).onForcedOffline.listen((
      _,
    ) {
      if (!state) return;
      _stopTracking();
      ref.read(ordersControllerProvider.notifier).stopPolling();
      state = false;
    });

    ref.onDispose(() {
      _forcedOfflineSub?.cancel();
      _positionSub?.cancel();
      _keepAliveTimer?.cancel();
      unawaited(RiderOnlineService.stop());
    });

    if (startedOnline) {
      Future.microtask(() {
        _startTracking();
        ref.read(ordersControllerProvider.notifier).startPolling();
      });
    }
    return startedOnline;
  }

  bool _busy = false;

  Future<Result<void, AppError>> toggle() async {
    if (state) {
      return goOffline();
    }
    return goOnline();
  }

  Future<Result<void, AppError>> goOnline() async {
    if (_busy) return const Result.success(null);
    _busy = true;
    try {
      return await _goOnline();
    } finally {
      _busy = false;
    }
  }

  Future<Result<void, AppError>> _goOnline() async {
    final locationService = ref.read(locationServiceProvider);
    final hasPermission = await locationService.ensurePermissions();
    if (!hasPermission) {
      return Result.failure(
        NetworkError('Location permission is required to go online'),
      );
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition();
      locationService.lastPosition = position;
    } catch (_) {
      // fall through — the availability ping will pick up the next fix
    }

    final result = await _repository.updateAvailability(
      true,
      lat: position?.latitude,
      lng: position?.longitude,
    );
    return result.when(
      success: (_) {
        state = true;
        ref.read(ordersControllerProvider.notifier).startPolling();
        _startTracking();
        return const Result.success(null);
      },
      failure: (error) => Result.failure(error),
    );
  }

  Future<Result<void, AppError>> goOffline() async {
    if (_busy) return const Result.success(null);
    _busy = true;
    try {
      return await _goOffline();
    } finally {
      _busy = false;
    }
  }

  Future<Result<void, AppError>> _goOffline() async {
    final result = await _repository.updateAvailability(false);
    _stopTracking();
    ref.read(ordersControllerProvider.notifier).stopPolling();
    state = false;
    return result.when(
      success: (_) => const Result.success(null),
      failure: (error) => Result.failure(error),
    );
  }

  void _startTracking() {
    // Ask Android to stop freezing us first.
    unawaited(RiderOnlineService.start());

    final locationService = ref.read(locationServiceProvider);
    locationService.startTracking();
    _positionSub?.cancel();
    _positionSub = locationService.positionStream.listen(_onPosition);

    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(
      const Duration(minutes: 3),
      (_) => _pingLocation(),
    );

    _liveLocationBeat?.cancel();
    _liveLocationBeat = Timer.periodic(const Duration(seconds: 10), (_) {
      final service = ref.read(locationServiceProvider);
      if (!service.isTracking) unawaited(_resumeTrackingIfPermitted());
      final last = service.lastPosition;
      if (last != null) _sendLiveLocation(last);
    });
    unawaited(_pingLocation());
  }

  /// Refreshes lastLocationAt server-side so dispatch keeps considering this
  /// rider.
  Future<void> _pingLocation() async {
    final service = ref.read(locationServiceProvider);
    Position? pos;
    try {
      // Without permission (first launch, before the permission setup screen)
      // both Geolocator calls throw.
      pos = service.lastPosition ?? await Geolocator.getLastKnownPosition();
      pos ??= await Geolocator.getCurrentPosition();
    } catch (_) {
      return; // No fix available at all — nothing useful to report.
    }
    service.lastPosition = pos;
    _lastPing = DateTime.now();
    // Heartbeat only — a body with coordinates never changes online/offline.
    await _repository.updateLocation(pos.latitude, pos.longitude);
  }

  /// Restarts the GPS stream after it died for lack of permission — the "online
  /// but invisible to dispatch until toggled off/on" first-launch bug.
  Future<void> _resumeTrackingIfPermitted() async {
    if (!state) return;
    final service = ref.read(locationServiceProvider);
    if (service.isTracking || !await service.hasLocationPermission()) return;
    if (!state) return;
    service.startTracking();
    await _pingLocation();
  }

  void _stopTracking() {
    _positionSub?.cancel();
    _positionSub = null;
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    _liveLocationBeat?.cancel();
    _liveLocationBeat = null;
    ref.read(locationServiceProvider).stopTracking();

    // The notification must go the moment the rider goes offline.
    unawaited(RiderOnlineService.stop());
  }

  void _onPosition(Position position) {
    final now = DateTime.now();
    if (now.difference(_lastPing) < const Duration(seconds: 4)) return;
    _lastPing = now;

    _repository.updateLocation(position.latitude, position.longitude);

    _sendLiveLocation(position);
  }

  /// Every delivery the rider holds gets the live position — each order's
  /// customer tracks the rider through its own order id.
  void _sendLiveLocation(Position position) {
    final ordersState = ref.read(ordersControllerProvider);
    if (ordersState is! OrdersLoaded || ordersState.activeOrders.isEmpty) {
      return;
    }

    final socket = ref.read(socketServiceProvider);
    // Only a real bearing is sent.
    final heading = (position.heading.isFinite && position.heading > 0)
        ? position.heading
        : null;
    for (final order in ordersState.activeOrders) {
      for (final id in locationUpdateIds(order)) {
        socket.sendLocationUpdate(
          orderId: id,
          lat: position.latitude,
          lng: position.longitude,
          heading: heading,
          speed: position.speed,
          accuracy: position.accuracy,
        );
      }
    }
  }
}

/// The ids a live position is sent under for [order].
List<String> locationUpdateIds(DeliveryOrder order) {
  final code = order.orderCode.trim();
  if (code.isEmpty || code == order.id) return [order.id];
  return [order.id, code];
}

final availabilityControllerProvider =
    NotifierProvider<AvailabilityController, bool>(AvailabilityController.new);
