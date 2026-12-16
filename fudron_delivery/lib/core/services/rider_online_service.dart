import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

/// Starts and stops the Android foreground service that keeps the app's process
/// alive while the rider is online.
class RiderOnlineService {
  static const MethodChannel _channel = MethodChannel(
    'app.fooddelivery/rider_online',
  );

  /// Starts the service, but only when location permission is actually held.
  static Future<bool> start() async {
    if (!Platform.isAndroid) return false;

    try {
      final permission = await Geolocator.checkPermission();
      final granted =
          permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      if (!granted) return false;
    } catch (_) {
      return false;
    }

    try {
      return await _channel.invokeMethod<bool>('start') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // Nothing useful to do — the notification is at worst orphaned until the
      // process dies, and the rider is offline server-side either way.
    }
  }
}
