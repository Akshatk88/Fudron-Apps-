import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Best-effort whitelisting so aggressive OEM battery managers stop blocking
/// the app's process from starting to show the new-order alert when killed.
class BatteryOptimizationService {
  BatteryOptimizationService._();

  /// Requests exemption from Doze/App Standby battery optimization.
  static Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      final status = await Permission.ignoreBatteryOptimizations.status;
      if (status.isGranted) return true;
      final result = await Permission.ignoreBatteryOptimizations.request();
      return result.isGranted;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('requestIgnoreBatteryOptimizations failed: $e');
      }
      return false;
    }
  }

  // Each entry is one OEM's Autostart/background-permission activity.
  static final List<_AutostartTarget> _targets = [
    _AutostartTarget(
      'com.miui.securitycenter',
      'com.miui.permcenter.autostart.AutoStartManagementActivity',
    ),
    _AutostartTarget(
      'com.coloros.safecenter',
      'com.coloros.safecenter.permission.startup.StartupAppListActivity',
    ),
    _AutostartTarget(
      'com.oppo.safe',
      'com.oppo.safe.permission.startup.StartupAppListActivity',
    ),
    _AutostartTarget(
      'com.iqoo.secure',
      'com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity',
    ),
    _AutostartTarget(
      'com.vivo.permissionmanager',
      'com.vivo.permissionmanager.activity.BgStartUpManagerActivity',
    ),
    _AutostartTarget(
      'com.huawei.systemmanager',
      'com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity',
    ),
    _AutostartTarget(
      'com.asus.mobilemanager',
      'com.asus.mobilemanager.autostart.AutoStartActivity',
    ),
    _AutostartTarget(
      'com.letv.android.letvsafe',
      'com.letv.android.letvsafe.AutobootManageActivity',
    ),
  ];

  /// Opens this device's manufacturer-specific Autostart settings screen, if
  /// one is recognized.
  static Future<bool> openAutostartSettings() async {
    if (!Platform.isAndroid) return false;
    for (final target in _targets) {
      try {
        final intent = AndroidIntent(
          action: 'android.intent.action.MAIN',
          componentName: '${target.package}/${target.activity}',
        );
        await intent.launch();
        return true;
      } catch (_) {
        // Not this device's manufacturer/firmware — try the next candidate.
        continue;
      }
    }
    return false;
  }
}

class _AutostartTarget {
  const _AutostartTarget(this.package, this.activity);
  final String package;
  final String activity;
}
