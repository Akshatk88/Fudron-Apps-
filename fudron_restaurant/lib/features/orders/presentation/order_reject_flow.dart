import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/router/app_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/core/services/new_order_action_channel.dart';
import 'package:food_user_application/core/services/order_resolution_tracker.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_reason_dialog.dart';

Future<void> promptAndRejectOrder(String orderId) async {
  if (orderId.isEmpty) return;

  // Silence first; the ring has nothing left to say once the app is in front.
  await NewOrderActionChannel.stopSound(orderId);
  // The in-app Accept/Reject dialog for this order would duplicate this one.
  OrderResolutionTracker.markResolved(orderId);

  final context = await _awaitNavigatorContext();
  if (context == null || !context.mounted) return;

  final reason = await showOrderReasonDialog(
    context,
    title: 'Reject this order?',
    confirmLabel: 'Reject',
  );
  if (reason == null) return;
  if (!context.mounted) return;

  final container = ProviderScope.containerOf(context);
  try {
    await container
        .read(liveOrdersControllerProvider.notifier)
        .updateStatus(orderId, 'cancelled_by_restaurant', note: reason);
    await NewOrderActionChannel.dismiss(orderId);
    await cancelFcmTrayCopy(orderId);
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          apiErrorMessage(e, 'Failed to reject order. Please try again.'),
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }
}

/// On a cold start the action arrives before the navigator exists, so wait for
/// it (and for the app to actually be on screen) rather than dropping the
/// rejection.
Future<BuildContext?> _awaitNavigatorContext() async {
  for (var i = 0; i < 50; i++) {
    final context = rootNavigatorKey.currentContext;
    final visible =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed ||
        WidgetsBinding.instance.lifecycleState == null;
    if (context != null && context.mounted && visible) return context;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  return null;
}
