import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// A decision the restaurant made on the native new-order notification.
class NewOrderAction {
  const NewOrderAction({required this.orderId, required this.accepted});

  final String orderId;
  final bool accepted;
}

/// Dart's side of the native new-order alert.
class NewOrderActionChannel {
  static const MethodChannel _channel = MethodChannel(
    'app.foodrestaurant/new_order_action',
  );

  static final StreamController<NewOrderAction> _actions =
      StreamController<NewOrderAction>.broadcast();

  /// Decisions pushed from native while the engine is alive.
  static Stream<NewOrderAction> get onAction => _actions.stream;

  static bool _handlerAttached = false;

  static void initialize() {
    if (_handlerAttached || !Platform.isAndroid) return;
    _handlerAttached = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onOrderAction') {
        final action = _parse(call.arguments);
        if (action != null) _actions.add(action);
      }
      return null;
    });
  }

  /// Read-and-clear, so the same decision is never acted on twice.
  static Future<NewOrderAction?> consumePendingAction() async {
    if (!Platform.isAndroid) return null;
    try {
      return _parse(
        await _channel.invokeMethod<dynamic>('consumePendingAction'),
      );
    } on PlatformException {
      // No decision is a normal, frequent outcome.
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Take down a showing alert and stop its ringing — used when the order is
  /// answered inside the app, or withdrawn.
  static Future<void> dismiss([String? orderId]) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('dismissOrderAlert', {
        'orderId': orderId,
      });
    } on PlatformException {
      // Worst case the alert lingers until its own timeout.
    } on MissingPluginException {
      // Older build without the native side.
    }
  }

  /// Stop the ringing without clearing the notification.
  static Future<void> stopSound([String? orderId]) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('stopAlertSound', {'orderId': orderId});
    } on PlatformException {
      // The ring has its own hard timeout, so this can only delay silence.
    } on MissingPluginException {
      // Older build without the native side.
    }
  }

  /// Start looping ringing sound for this order.
  static Future<void> startSound(
    String orderId, {
    int ringMillis = 60000,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('startAlertSound', {
        'orderId': orderId,
        'ringMillis': ringMillis,
      });
    } on PlatformException {
      // Ignored
    } on MissingPluginException {
      // Ignored
    }
  }

  /// Show the native high-priority heads-up notification with Accept/Reject
  /// actions.
  static Future<void> showAlert(Map<String, dynamic> data) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('showOrderAlert', {
        'data': data.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      });
    } on PlatformException {
      // Ignored
    } on MissingPluginException {
      // Ignored
    }
  }

  static NewOrderAction? _parse(dynamic raw) {
    if (raw is! Map) return null;
    final orderId = raw['orderId']?.toString();
    if (orderId == null || orderId.isEmpty) return null;
    return NewOrderAction(orderId: orderId, accepted: raw['accepted'] == true);
  }
}
