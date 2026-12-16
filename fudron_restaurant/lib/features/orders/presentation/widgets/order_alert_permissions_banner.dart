import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One Android setting the new-order ring / overlay depends on.
enum OrderAlertSetting {
  notifications('notifications', 'Notifications'),
  overlay('overlay', 'Display over other apps'),
  fullScreen('fullScreen', 'Full-screen alerts'),
  battery('battery', 'No battery restriction');

  const OrderAlertSetting(this.key, this.label);
  final String key;
  final String label;
}

/// Reads / opens the settings the new-order alert needs (MainActivity).
class OrderAlertPermissions {
  static const _channel = MethodChannel('app.foodrestaurant/alert_permissions');

  /// The settings that are off.
  static Future<List<OrderAlertSetting>> missing() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('status');
      if (raw == null) return const [];
      return [
        for (final s in OrderAlertSetting.values)
          if (raw[s.key] == false) s,
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  static Future<void> open(OrderAlertSetting setting) async {
    try {
      await _channel.invokeMethod<bool>('open', {'which': setting.key});
    } on PlatformException {
      // Nothing to open on this phone.
    } on MissingPluginException {
      // Older build.
    }
  }
}

/// Red card on the Orders home listing what blocks the new-order ring and
/// popup; hidden once everything is allowed.
class OrderAlertPermissionsBanner extends StatefulWidget {
  const OrderAlertPermissionsBanner({super.key});

  @override
  State<OrderAlertPermissionsBanner> createState() =>
      _OrderAlertPermissionsBannerState();
}

class _OrderAlertPermissionsBannerState
    extends State<OrderAlertPermissionsBanner> {
  List<OrderAlertSetting> _missing = const [];
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final missing = await OrderAlertPermissions.missing();
    if (mounted) setState(() => _missing = missing);
  }

  @override
  Widget build(BuildContext context) {
    if (_missing.isEmpty) return const SizedBox.shrink();
    const red = Color(0xFFD32F2F);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: red.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notifications_off_rounded, color: red, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'New orders may not ring',
                  style: TextStyle(fontWeight: FontWeight.w700, color: red),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Allow these so new orders ring and pop up even when the app is closed:',
            style: TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final s in _missing)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(s.label),
                  onPressed: () => OrderAlertPermissions.open(s),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
