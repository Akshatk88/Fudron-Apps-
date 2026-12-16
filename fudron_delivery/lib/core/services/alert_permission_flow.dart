import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// The permissions the full-screen offer card depends on.
enum AlertPermission {
  /// Without it nothing is shown at all.
  notifications,

  /// Android 14+ denies this by default to anything that is not a calling or
  /// alarm app.
  fullScreenIntent,

  /// "Display over other apps".
  overlay,

  /// Doze defers FCM for battery-optimised apps, so an offer can arrive minutes
  /// late or after the window has closed.
  batteryOptimisation,
}

extension AlertPermissionCopy on AlertPermission {
  String get title => switch (this) {
    AlertPermission.notifications => 'Allow notifications',
    AlertPermission.fullScreenIntent => 'Full-screen order alerts',
    AlertPermission.overlay => 'Display over other apps',
    AlertPermission.batteryOptimisation => 'Unrestricted battery usage',
  };

  String get description => switch (this) {
    AlertPermission.notifications =>
      'Required to tell you an order has arrived at all.',
    AlertPermission.fullScreenIntent =>
      'Lets the order card cover your screen and wake your phone, instead of '
          'appearing as a banner you can miss.',
    AlertPermission.overlay =>
      'Shows the order card on top of whatever you are doing, so you can accept '
          'without opening the app.',
    AlertPermission.batteryOptimisation =>
      'Stops Android delaying orders while your screen is off. The most common '
          'reason riders stop being offered work.',
  };

  /// Missing this means orders are missed outright, not merely degraded.
  bool get isCritical => this != AlertPermission.overlay;
}

/// Checks and requests the permissions the offer card needs.
class AlertPermissionFlow {
  static const MethodChannel _channel = MethodChannel(
    'app.fooddelivery/device_readiness',
  );

  /// Never defaults to "granted".
  static Future<bool> _nativeBool(String method) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> isGranted(AlertPermission permission) async {
    if (!Platform.isAndroid) return true;
    return switch (permission) {
      AlertPermission.notifications => Permission.notification.isGranted,
      AlertPermission.fullScreenIntent => _nativeBool('canUseFullScreenIntent'),
      AlertPermission.overlay => _nativeBool('canDrawOverlays'),
      AlertPermission.batteryOptimisation => _nativeBool(
        'isIgnoringBatteryOptimizations',
      ),
    };
  }

  static Future<List<AlertPermission>> missing() async {
    if (!Platform.isAndroid) return const [];
    final result = <AlertPermission>[];
    for (final permission in AlertPermission.values) {
      if (!await isGranted(permission)) result.add(permission);
    }
    return result;
  }

  /// Opens the grant path for one permission.
  static Future<bool> request(AlertPermission permission) async {
    if (!Platform.isAndroid) return true;
    return switch (permission) {
      // The only one with a real runtime dialog.
      AlertPermission.notifications =>
        (await Permission.notification.request()).isGranted,
      AlertPermission.fullScreenIntent => _nativeBool(
        'requestFullScreenIntent',
      ),
      AlertPermission.overlay => _nativeBool('requestOverlay'),
      AlertPermission.batteryOptimisation => _nativeBool(
        'requestIgnoreBatteryOptimizations',
      ),
    };
  }

  /// Walk the rider through every outstanding permission, one screen at a time.
  static Future<List<AlertPermission>> runSequentially() async {
    if (!Platform.isAndroid) return const [];

    for (final permission in await missing()) {
      if (await isGranted(permission)) continue;

      final opened = await request(permission);

      // The notification dialog resolves in place without backgrounding the
      // app, so there is no resume to wait for.
      if (permission == AlertPermission.notifications) continue;

      if (opened) await waitForResume();
    }

    return missing();
  }

  /// Wait for the app to return to the foreground, with a ceiling.
  static Future<void> waitForResume({
    Duration timeout = const Duration(minutes: 2),
  }) async {
    // The Settings screen / system dialog usually takes the app out of the
    // foreground *before* this observer is registered.
    final alreadyAway =
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
    final observer = _ResumeObserver(wasPaused: alreadyAway);
    WidgetsBinding.instance.addObserver(observer);
    try {
      if (!alreadyAway) {
        // Still in front: the screen is about to open, or never did (some OEMs
        // report success without opening anything).
        final left = await observer.left
            .then((_) => true)
            .timeout(const Duration(seconds: 2), onTimeout: () => false);
        if (!left) return;
      }
      await observer.resumed.timeout(timeout);
    } on TimeoutException {
      // Move on to the next permission rather than stalling the sequence.
    } finally {
      WidgetsBinding.instance.removeObserver(observer);
      observer.dispose();
    }

    // Settings state is not always readable the instant the app resumes.
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }
}

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver({bool wasPaused = false}) : _wasPaused = wasPaused;

  final Completer<void> _completer = Completer<void>();
  final Completer<void> _left = Completer<void>();

  /// Only fires on a resume that follows a real backgrounding, so the resume
  /// caused by opening the Settings page cannot immediately satisfy its own
  /// wait.
  bool _wasPaused;

  Future<void> get resumed => _completer.future;

  /// Completes once the app has left the foreground.
  Future<void> get left => _left.future;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _wasPaused = true;
      if (!_left.isCompleted) _left.complete();
      return;
    }
    if (state == AppLifecycleState.resumed &&
        _wasPaused &&
        !_completer.isCompleted) {
      _completer.complete();
    }
  }

  void dispose() {
    if (!_completer.isCompleted) _completer.complete();
    if (!_left.isCompleted) _left.complete();
  }
}

/// Outstanding permissions, for the banner.
class AlertPermissionController extends AsyncNotifier<List<AlertPermission>> {
  bool _walkInFlight = false;

  @override
  Future<List<AlertPermission>> build() => AlertPermissionFlow.missing();

  Future<void> refresh() async {
    state = AsyncData(await AlertPermissionFlow.missing());
  }

  /// Run the guided sequence.
  Future<void> runSequentially() async {
    if (_walkInFlight) return;
    _walkInFlight = true;
    try {
      state = AsyncData(await AlertPermissionFlow.runSequentially());
    } finally {
      _walkInFlight = false;
    }
  }

  /// Fix one permission from the banner.
  Future<void> fix(AlertPermission permission) async {
    await AlertPermissionFlow.request(permission);
    await refresh();
  }
}

final alertPermissionControllerProvider =
    AsyncNotifierProvider<AlertPermissionController, List<AlertPermission>>(
      AlertPermissionController.new,
    );
