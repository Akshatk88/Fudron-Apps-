import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'new_order_overlay_bridge.dart';

/// One prerequisite for reliably receiving orders.
class ReadinessCheck {
  const ReadinessCheck({
    required this.id,
    required this.title,
    required this.description,
    required this.satisfied,
    required this.critical,
  });

  final String id;
  final String title;
  final String description;
  final bool satisfied;

  /// Critical means orders will be missed outright, not merely degraded.
  final bool critical;
}

/// Checks the device settings that decide whether a rider actually receives
/// orders, and opens the right screen to fix each one.
class DeviceReadinessService {
  static const MethodChannel _channel = MethodChannel(
    'app.fooddelivery/device_readiness',
  );

  static Future<T> _call<T>(String method, T fallback) async {
    if (!Platform.isAndroid) return fallback;
    try {
      final value = await _channel.invokeMethod<T>(method);
      return value ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<String> manufacturer() async {
    final value = await _call<String>('manufacturer', '');
    return value.toLowerCase();
  }

  /// True when this ROM exposes an autostart screen at all.
  static Future<bool> hasAutoStartSettings() =>
      _call<bool>('hasAutoStartSettings', false);

  static Future<List<ReadinessCheck>> evaluate() async {
    if (!Platform.isAndroid) return const [];

    final notifications = await Permission.notification.isGranted;
    final battery = await _call<bool>('isIgnoringBatteryOptimizations', true);
    final overlay = await NewOrderOverlayBridge.hasOverlayPermission();
    final hasAutoStart = await hasAutoStartSettings();

    return [
      ReadinessCheck(
        id: 'notifications',
        title: 'Order notifications',
        description:
            'Required to alert you when a new order arrives. Without this you '
            'will not be told about orders at all.',
        satisfied: notifications,
        critical: true,
      ),
      ReadinessCheck(
        id: 'battery',
        title: 'Unrestricted battery usage',
        description:
            'Stops Android pausing the app when your screen is off. This is the '
            'most common reason riders stop getting orders after a while.',
        satisfied: battery,
        critical: true,
      ),
      if (hasAutoStart)
        const ReadinessCheck(
          id: 'autostart',
          title: 'Autostart / background run',
          description:
              'Your phone brand blocks apps from running in the background '
              'unless you allow it here. Turn on Autostart for this app.',
          satisfied: false,
          critical: true,
        ),
      ReadinessCheck(
        id: 'overlay',
        title: 'Display over other apps',
        description:
            'Shows the order card on top of whatever you are doing, so you can '
            'accept without opening the app.',
        satisfied: overlay,
        critical: true,
      ),
    ];
  }

  static Future<void> fix(String id) async {
    switch (id) {
      case 'notifications':
        await Permission.notification.request();
        if (!await Permission.notification.isGranted) {
          await _call<bool>('openAppSettings', false);
        }
        break;
      case 'battery':
        await _call<bool>('requestIgnoreBatteryOptimizations', false);
        break;
      case 'autostart':
        final opened = await _call<bool>('openAutoStartSettings', false);
        if (!opened) await _call<bool>('openAppSettings', false);
        break;
      case 'overlay':
        await NewOrderOverlayBridge.requestOverlayPermission();
        break;
    }
  }

  /// Whether anything the rider must fix is still outstanding.
  static Future<bool> hasBlockingIssues() async {
    final checks = await evaluate();
    return checks.any((c) => c.critical && !c.satisfied && c.id != 'autostart');
  }
}
