import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/core/error/result.dart';
import 'package:food_user_application/core/router/app_router.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/core/services/new_order_overlay_bridge.dart';
import 'package:food_user_application/core/services/referral_tracking_service.dart';
import 'package:food_user_application/core/theme/app_theme.dart';
import 'package:food_user_application/core/theme/theme_mode_provider.dart';
import 'package:food_user_application/features/orders/application/active_trip_visibility_controller.dart';
import 'package:food_user_application/features/orders/application/incoming_order_controller.dart';
import 'package:food_user_application/features/orders/application/orders_controller.dart';
import 'package:food_user_application/features/orders/application/orders_state.dart';
import 'package:food_user_application/features/orders/application/pending_customer_rating_controller.dart';
import 'package:food_user_application/features/orders/data/orders_repository.dart';
import 'package:food_user_application/features/orders/presentation/screens/active_trip_screen.dart';
import 'package:food_user_application/features/orders/presentation/widgets/decline_reason_sheet.dart';
import 'package:food_user_application/features/orders/presentation/screens/incoming_order_screen.dart';
import 'package:food_user_application/core/presentation/widgets/no_network_overlay.dart';
import 'package:food_user_application/core/services/network_controller.dart';
import 'package:food_user_application/core/services/app_messenger.dart';
import 'package:food_user_application/features/orders/presentation/screens/rate_customer_screen.dart';
import 'package:food_user_application/features/settings/application/business_settings_controller.dart';

import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase.initializeApp error: $e');
  }

  runApp(const ProviderScope(child: FoodDeliveryApp()));
}

class FoodDeliveryApp extends ConsumerStatefulWidget {
  const FoodDeliveryApp({super.key});

  @override
  ConsumerState<FoodDeliveryApp> createState() => _FoodDeliveryAppState();
}

class _FoodDeliveryAppState extends ConsumerState<FoodDeliveryApp>
    with WidgetsBindingObserver {
  StreamSubscription<Map<String, dynamic>>? _autoAcceptSub;
  final Set<String> _processingAcceptOrderIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NewOrderOverlayBridge.initialize();
    _autoAcceptSub = NewOrderOverlayBridge.onAutoAccept.listen((data) {
      final orderId = data['orderId']?.toString();
      if (orderId != null && orderId.isNotEmpty) {
        _handleAutoAccept(orderId);
      }
    });

    Future.microtask(() {
      unawaited(
        ref.read(fcmServiceProvider).initialize().catchError((Object e) {
          debugPrint('[FCM] initialize failed: $e');
        }),
      );
      unawaited(ref.read(businessSettingsControllerProvider.notifier).load());
      ReferralTrackingService.initialize();
      _consumeOverlayHandoff();
    });
  }

  @override
  void dispose() {
    _autoAcceptSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The in-app card rings for its offer now; silence the overlay copy.
      ref.read(incomingOrderControllerProvider.notifier).onAppResumed();
      _consumeOverlayHandoff();

      // Pick up admin setting changes made while the app was backgrounded.
      unawaited(ref.read(businessSettingsControllerProvider.notifier).load());

      // Re-register the push token on every resume.
      unawaited(ref.read(fcmServiceProvider).registerToken());
    }
  }

  Future<void> _handleAutoAccept(String orderId) async {
    if (_processingAcceptOrderIds.contains(orderId)) return;
    _processingAcceptOrderIds.add(orderId);
    try {
      await _acceptFromHandoff(orderId);
    } finally {
      Future.delayed(
        const Duration(seconds: 5),
        () => _processingAcceptOrderIds.remove(orderId),
      );
    }
  }

  Future<void> _acceptFromHandoff(String orderId) async {
    debugPrint('[Handoff] Auto-accepting order directly: orderId=$orderId');
    final incoming = ref.read(incomingOrderControllerProvider.notifier);
    ref.read(activeTripVisibilityControllerProvider.notifier).show();
    await incoming.acceptById(orderId);
  }

  /// Consumes launch order handoff from the native overlay or fallback
  /// notification, and flushes any pending rejections recorded natively.
  Future<void> _consumeOverlayHandoff() async {
    // 1.
    try {
      final rejectedIds = await NewOrderOverlayBridge.takePendingRejections();
      if (rejectedIds.isNotEmpty) {
        debugPrint(
          '[Handoff] Flushing ${rejectedIds.length} pending rejections: $rejectedIds',
        );
        final incoming = ref.read(incomingOrderControllerProvider.notifier);
        final ordersController = ref.read(ordersControllerProvider.notifier);
        for (final id in rejectedIds) {
          incoming.markResolved(id);
          unawaited(ordersController.rejectOrder(id));
        }
      }
    } catch (e) {
      debugPrint('[Handoff] Error taking pending rejections: $e');
    }

    // 2.
    try {
      final launchData = await NewOrderOverlayBridge.consumeLaunchOrder();
      if (launchData == null || !mounted) return;

      final orderId = launchData['orderId']?.toString();
      if (orderId == null || orderId.isEmpty) return;

      final autoAccept = launchData['autoAccept'] == true;
      final decline = launchData['decline'] == true;
      debugPrint(
        '[Handoff] Consumed launch order: orderId=$orderId, autoAccept=$autoAccept',
      );

      if (autoAccept) {
        // Accept must never ask twice: do not show the in-app card at all.
        await _handleAutoAccept(orderId);
      } else if (decline) {
        await _declineWithReason(orderId);
      } else {
        // If not autoAccept (e.g. rider tapped fallback notification body),
        // load details and show card.
        final incoming = ref.read(incomingOrderControllerProvider.notifier);
        final repo = ref.read(ordersRepositoryProvider);
        final result = await repo.getOfferDetails(orderId);
        if (!mounted) return;
        result.when(
          success: (order) {
            incoming.show(order);
          },
          failure: (err) {
            debugPrint(
              '[Handoff] Failed to fetch order details for $orderId: $err',
            );
          },
        );
      }
    } catch (e) {
      debugPrint('[Handoff] Error consuming launch order: $e');
    }
  }

  /// A Decline pressed on the notification or overlay opens the app here
  /// instead of rejecting in the background: the rider gives a reason first.
  Future<void> _declineWithReason(String orderId) async {
    final incoming = ref.read(incomingOrderControllerProvider.notifier);
    // Silence the alert; the reason sheet replaces the card for this offer.
    incoming.markResolved(orderId);
    // Only this order's overlay, not another offer's that may be up now.
    unawaited(NewOrderOverlayBridge.dismissOverlay(orderIds: [orderId]));

    BuildContext? context;
    for (var i = 0; i < 25 && mounted; i++) {
      context = rootNavigatorKey.currentContext;
      if (context != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (context == null || !context.mounted) return;

    final reason = await showDeclineReasonSheet(context);
    if (reason == null) return;
    await incoming.declineById(orderId, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final goRouter = ref.watch(goRouterProvider);

    final themeMode = ref.watch(themeModeProvider);

    // Phones are designed at 375x812.
    final viewSize =
        MediaQuery.maybeSizeOf(context) ??
        MediaQueryData.fromView(View.of(context)).size;
    const maxUiScale = 1.25;
    final widthScale = math.min(viewSize.shortestSide / 375, maxUiScale);
    final designSize = Size(
      widthScale > 0 ? viewSize.width / widthScale : 375,
      math.max(812, viewSize.longestSide / maxUiScale),
    );

    return ScreenUtilInit(
      designSize: designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Fudron Partner',
          scaffoldMessengerKey: appMessengerKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: goRouter,
          builder: (context, routedChild) {
            final isDarkMode = Theme.of(context).brightness == Brightness.dark;
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.85,
                  maxScaleFactor: 1.2,
                ),
              ),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: isDarkMode
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                child: Stack(
                  children: [
                    ?routedChild,
                    Consumer(
                      builder: (context, ref, _) {
                        final hasActiveOrder = ref.watch(
                          ordersControllerProvider.select(
                            (s) => s is OrdersLoaded && s.currentOrder != null,
                          ),
                        );
                        final showTrip = ref.watch(
                          activeTripVisibilityControllerProvider,
                        );
                        if (!hasActiveOrder || !showTrip) {
                          return const SizedBox.shrink();
                        }
                        return const ActiveTripScreen();
                      },
                    ),
                    Consumer(
                      builder: (context, ref, _) {
                        final incomingOrder = ref.watch(
                          incomingOrderControllerProvider,
                        );
                        if (incomingOrder == null) {
                          return const SizedBox.shrink();
                        }
                        return IncomingOrderScreen(
                          key: ValueKey(incomingOrder.id),
                          order: incomingOrder,
                        );
                      },
                    ),
                    Consumer(
                      builder: (context, ref, _) {
                        final pendingRating = ref.watch(
                          pendingCustomerRatingControllerProvider,
                        );
                        if (pendingRating == null) {
                          return const SizedBox.shrink();
                        }
                        return RateCustomerScreen(
                          key: ValueKey(pendingRating.id),
                          order: pendingRating,
                        );
                      },
                    ),
                    Consumer(
                      builder: (context, ref, _) {
                        final isOnline = ref.watch(networkControllerProvider);
                        if (isOnline) return const SizedBox.shrink();
                        return const NoNetworkOverlay();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
