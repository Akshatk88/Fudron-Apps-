import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

/// Bridge between Flutter and the native Android WindowManager overlay.
class NewOrderOverlayBridge {
  static const MethodChannel _channel = MethodChannel(
    'com.delivery.fudron/new_order_overlay',
  );

  static final StreamController<Map<String, dynamic>> _autoAcceptController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Stream emitting incoming auto-accept requests fired by the native activity
  static Stream<Map<String, dynamic>> get onAutoAccept =>
      _autoAcceptController.stream;

  static bool requestAccept(String orderId) {
    if (orderId.isEmpty || !_autoAcceptController.hasListener) return false;
    _autoAcceptController.add({'orderId': orderId, 'autoAccept': true});
    return true;
  }

  static bool _initialized = false;

  /// Initializes the MethodChannel handler to receive calls from Kotlin
  static void initialize() {
    if (_initialized || !Platform.isAndroid) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAutoAcceptOrder') {
        try {
          final data = (call.arguments as Map<dynamic, dynamic>)
              .cast<String, dynamic>();
          _autoAcceptController.add(data);
        } catch (_) {}
      }
    });
  }

  /// Consumes the order passed when the driver clicks ACCEPT on the native
  /// overlay.
  static Future<Map<String, dynamic>?> consumeLaunchOrder() async {
    if (!Platform.isAndroid) return null;
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'consumeLaunchOrder',
      );
      if (res != null) {
        return res.cast<String, dynamic>();
      }
    } catch (_) {
      // Ignored (e.g. background isolate or unsupported platform)
    }
    return null;
  }

  /// Retrieves and clears any order IDs the rider declined via the native
  /// overlay or notification while the Flutter engine was paused or
  /// backgrounded.
  static Future<List<String>> takePendingRejections() async {
    if (!Platform.isAndroid) return const [];
    try {
      final res = await _channel.invokeMethod<List<dynamic>>(
        'takePendingRejections',
      );
      if (res != null) {
        return res.cast<String>();
      }
    } catch (_) {
      // Ignored
    }
    return const [];
  }

  /// Checks whether the app has SYSTEM_ALERT_WINDOW permission.
  static Future<bool> hasOverlayPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system settings screen for granting SYSTEM_ALERT_WINDOW.
  static Future<bool> requestOverlayPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('requestOverlayPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Dismisses the native overlay.
  static Future<void> dismissOverlay({Iterable<String?>? orderIds}) async {
    if (!Platform.isAndroid) return;
    final ids = orderIds
        ?.map((id) => id?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (orderIds != null && (ids == null || ids.isEmpty)) return;
    try {
      await _channel.invokeMethod<void>(
        'dismissOverlay',
        ids == null ? null : {'orderIds': ids},
      );
    } catch (_) {
      // Ignored
    }
  }

  /// Raises the native new-order overlay for a socket offer that arrived while
  /// the app is backgrounded (Kotlin ignores it when the app is in front).
  static Future<void> showOverlay(Map<String, dynamic> data) async {
    if (!Platform.isAndroid) return;
    try {
      final flat = <String, String>{};
      data.forEach((k, v) {
        if (v == null || v is Map || v is List) return;
        flat[k] = v.toString();
      });
      await _channel.invokeMethod<bool>('showOverlay', flat);
    } catch (_) {
      // Ignored
    }
  }
}
