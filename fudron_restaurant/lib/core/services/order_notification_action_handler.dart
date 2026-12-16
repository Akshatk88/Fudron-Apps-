import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:food_user_application/config/constants/app_constants.dart';

const orderAcceptActionId = 'accept_order';
const orderRejectActionId = 'reject_order';

Map<String, dynamic>? _decodePayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

/// Handles taps on the Accept/Reject buttons of the new-order notification.
@pragma('vm:entry-point')
Future<void> notificationBackgroundResponseHandler(
  NotificationResponse response,
) async {
  final actionId = response.actionId;
  // Reject is deliberately not handled here: it opens the app, where a reason
  // is collected first (see promptAndRejectOrder).
  if (actionId != orderAcceptActionId) return;

  final orderId = _decodePayload(response.payload)?['orderId'] as String?;
  if (orderId == null || orderId.isEmpty) return;

  // A background isolate starts with no plugins registered.
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {
    // Already initialized, or a platform where it does not apply.
  }

  await submitOrderDecision(
    orderId: orderId,
    accepted: actionId == orderAcceptActionId,
  );
}

/// Send the restaurant's accept/reject to the server.
Future<bool> submitOrderDecision({
  required String orderId,
  required bool accepted,
}) async {
  if (orderId.isEmpty) return false;

  final orderStatus = accepted ? 'confirmed' : 'cancelled_by_restaurant';

  try {
    const storage = FlutterSecureStorage();
    final token = await storage.read(key: 'access_token');
    if (token == null || token.isEmpty) return false;

    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        headers: {'Authorization': 'Bearer $token'},
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
    await dio.patch(
      '/food/restaurant/orders/$orderId/status',
      data: {'orderStatus': orderStatus},
    );
    return true;
  } catch (_) {
    // Best-effort — this may be running in an isolate with no UI to surface a
    // retry.
    return false;
  }
}
