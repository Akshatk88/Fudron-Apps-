import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../platform/location/location_service.dart';

enum LiveLocationStatus {
  /// Waiting on the permission prompt or the GPS fix.
  loading,

  /// [LiveLocationState.place] is the user's current position and address.
  ready,

  /// Permission was refused; it can still be asked for again.
  permissionDenied,

  /// Permission was refused for good — only the system settings can grant it.
  permissionBlocked,

  /// The device's location switch is off.
  serviceOff,

  /// Permission is fine but no fix could be obtained.
  failed,
}

class LiveLocationState {
  const LiveLocationState({required this.status, this.place});

  final LiveLocationStatus status;

  /// The last good position and its address.
  final UserLocationResult? place;

  bool get hasFix => place != null && place!.isSuccess;

  ({double lat, double lng})? get latLng =>
      hasFix ? (lat: place!.latitude!, lng: place!.longitude!) : null;

  /// The fix on a ~1 km grid, so listeners react to the user moving to a new
  /// area rather than to GPS jitter.
  String? get cell => hasFix
      ? '${place!.latitude!.toStringAsFixed(2)},'
            '${place!.longitude!.toStringAsFixed(2)}'
      : null;
}

final liveLocationProvider =
    NotifierProvider<LiveLocationNotifier, LiveLocationState>(
      LiveLocationNotifier.new,
    );

class LiveLocationNotifier extends Notifier<LiveLocationState> {
  static const _promptedKey = 'location_permission_prompted';
  static const _cacheKey = 'live_location_cache_v1';

  final LocationService _service = LocationService();
  final Completer<void> _settled = Completer<void>();
  bool _refreshing = false;

  /// Completes once the first attempt (prompt, fix and address) has finished,
  /// whatever its outcome — for callers that must not guess a location.
  Future<void> get settled => _settled.future;

  @override
  LiveLocationState build() {
    unawaited(_start());
    return const LiveLocationState(status: LiveLocationStatus.loading);
  }

  Future<void> _start() async {
    final cached = await _readCache();
    if (cached != null && state.place == null) {
      state = LiveLocationState(
        status: LiveLocationStatus.loading,
        place: cached,
      );
    }
    await refresh();
  }

  /// Fetches the current position and address.
  Future<void> refresh({bool userInitiated = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      state = LiveLocationState(
        status: LiveLocationStatus.loading,
        place: state.place,
      );

      final prefs = await SharedPreferences.getInstance();
      final prompted = prefs.getBool(_promptedKey) ?? false;
      final permission = await Geolocator.checkPermission();
      final granted =
          permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;

      if (!granted && prompted && !userInitiated) {
        // Already asked once: stay quiet.
        state = LiveLocationState(
          status: permission == LocationPermission.deniedForever
              ? LiveLocationStatus.permissionBlocked
              : LiveLocationStatus.permissionDenied,
        );
        return;
      }

      final result = await _service.getCurrentLocationAndAddress();
      // Only count the prompt as shown once it could have been (a switched-off
      // GPS returns before the permission is requested).
      if (!result.isServiceDisabled) await prefs.setBool(_promptedKey, true);

      if (result.isSuccess) {
        state = LiveLocationState(
          status: LiveLocationStatus.ready,
          place: result,
        );
        await _writeCache(result);
      } else if (result.isServiceDisabled) {
        state = const LiveLocationState(status: LiveLocationStatus.serviceOff);
      } else if (result.isPermanentlyDenied) {
        state = const LiveLocationState(
          status: LiveLocationStatus.permissionBlocked,
        );
      } else if (result.isPermissionDenied) {
        state = const LiveLocationState(
          status: LiveLocationStatus.permissionDenied,
        );
      } else {
        // Permission is fine but the fix timed out: a remembered place is still
        // the best answer; with none, say so.
        state = LiveLocationState(
          status: state.place != null
              ? LiveLocationStatus.ready
              : LiveLocationStatus.failed,
          place: state.place,
        );
      }
    } finally {
      _refreshing = false;
      if (!_settled.isCompleted) _settled.complete();
    }
  }

  /// What tapping an unresolved location should do: ask again, or send the user
  /// to the setting that fixes it.
  Future<void> resolve() async {
    switch (state.status) {
      case LiveLocationStatus.permissionBlocked:
        await Geolocator.openAppSettings();
      case LiveLocationStatus.serviceOff:
        await Geolocator.openLocationSettings();
      case LiveLocationStatus.loading:
      case LiveLocationStatus.ready:
      case LiveLocationStatus.permissionDenied:
      case LiveLocationStatus.failed:
        await refresh(userInitiated: true);
    }
  }

  Future<UserLocationResult?> _readCache() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_cacheKey);
      if (raw == null) return null;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final lat = (m['lat'] as num?)?.toDouble();
      final lng = (m['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return UserLocationResult(
        latitude: lat,
        longitude: lng,
        building: (m['building'] ?? '').toString(),
        street: (m['street'] ?? '').toString(),
        area: (m['area'] ?? '').toString(),
        landmark: (m['landmark'] ?? '').toString(),
        city: (m['city'] ?? '').toString(),
        state: (m['state'] ?? '').toString(),
        pincode: (m['pincode'] ?? '').toString(),
        fullAddress: (m['fullAddress'] ?? '').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(UserLocationResult r) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _cacheKey,
        jsonEncode({
          'lat': r.latitude,
          'lng': r.longitude,
          'building': r.building,
          'street': r.street,
          'area': r.area,
          'landmark': r.landmark,
          'city': r.city,
          'state': r.state,
          'pincode': r.pincode,
          'fullAddress': r.fullAddress,
        }),
      );
    } catch (_) {
      // The cache only saves a blank header at the next launch; losing a write
      // must never surface as an error.
    }
  }
}
