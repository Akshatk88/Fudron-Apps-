import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/theme/app_theme.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/core/services/new_order_action_channel.dart';
import 'package:food_user_application/core/services/order_alert_service.dart';
import 'package:food_user_application/core/services/order_notification_action_handler.dart';
import 'package:food_user_application/core/services/order_resolution_tracker.dart';
import 'package:food_user_application/config/router/app_router.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/order_reject_flow.dart';
import 'package:food_user_application/config/theme/theme_mode_provider.dart';
import 'package:food_user_application/core/services/network_controller.dart';
import 'package:food_user_application/core/widgets/no_network_overlay.dart';

class FoodUserApplication extends ConsumerStatefulWidget {
  const FoodUserApplication({super.key});

  @override
  ConsumerState<FoodUserApplication> createState() =>
      _FoodUserApplicationState();
}

class _FoodUserApplicationState extends ConsumerState<FoodUserApplication>
    with WidgetsBindingObserver {
  StreamSubscription<NewOrderAction>? _orderActionSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Attached before anything else can produce a decision.
    NewOrderActionChannel.initialize();
    _orderActionSub = NewOrderActionChannel.onAction.listen(_handleOrderAction);

    // Ensure notification permission is requested and token saved on startup
    unawaited(
      ref.read(fcmServiceProvider).requestPermission().then((_) {
        ref.read(fcmServiceProvider).saveTokenToServer();
      }),
    );

    unawaited(_consumePendingOrderAction());
  }

  @override
  void dispose() {
    _orderActionSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Carry out a decision made on the native new-order alert.
  Future<void> _handleOrderAction(NewOrderAction action) async {
    if (!action.accepted) {
      await promptAndRejectOrder(action.orderId);
      return;
    }
    OrderResolutionTracker.markResolved(action.orderId);
    await submitOrderDecision(
      orderId: action.orderId,
      accepted: action.accepted,
    );
    // Clear the alert and stop ringing either way
    await NewOrderActionChannel.stopSound(action.orderId);
    if (!mounted) {
      await NewOrderActionChannel.dismiss(action.orderId);
      return;
    }
    await ref.read(orderAlertServiceProvider).orderAnswered(action.orderId);
    if (!mounted) return;
    ref.read(liveOrdersControllerProvider.notifier).refresh();
  }

  Future<void> _consumePendingOrderAction() async {
    final action = await NewOrderActionChannel.consumePendingAction();
    if (action == null) return;
    await _handleOrderAction(action);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(liveOrdersControllerProvider.notifier).refresh();

      unawaited(_consumePendingOrderAction());

      // Re-register the push token on every resume.
      unawaited(ref.read(fcmServiceProvider).saveTokenToServer());
    }
  }

  @override
  Widget build(BuildContext context) {
    final goRouter = ref.watch(goRouterProvider);
    final currentThemeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: currentThemeMode,
      routerConfig: goRouter,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.2,
            ),
          ),
          child: Stack(
            children: [
              ?child,
              Consumer(
                builder: (context, ref, _) {
                  final isOnline = ref.watch(networkControllerProvider);
                  if (isOnline) return const SizedBox.shrink();
                  return const NoNetworkOverlay();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
