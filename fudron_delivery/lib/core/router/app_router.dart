import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/features/chat/presentation/screens/chat_order_loader.dart';
import 'package:food_user_application/features/splash/presentation/screens/splash_screen.dart';
import 'package:food_user_application/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:food_user_application/features/main/presentation/screens/main_screen.dart';
import 'package:food_user_application/features/profile/presentation/screens/driver_details_screen.dart';
import 'package:food_user_application/features/profile/presentation/screens/driver_id_card_screen.dart';
import 'package:food_user_application/features/profile/presentation/screens/my_ratings_screen.dart';
import 'package:food_user_application/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:food_user_application/features/refer_earn/presentation/screens/refer_earn_screen.dart';
import 'package:food_user_application/features/refer_earn/presentation/screens/referral_ticket_result_screen.dart';
import 'package:food_user_application/features/auth/presentation/screens/phone_login_screen.dart';
import 'package:food_user_application/features/auth/presentation/screens/otp_verify_screen.dart';
import 'package:food_user_application/features/auth/presentation/screens/registration_screen.dart';
import 'package:food_user_application/features/auth/presentation/screens/account_status_screen.dart';
import 'package:food_user_application/features/orders/presentation/screens/order_detail_screen.dart';
import 'package:food_user_application/features/history/presentation/screens/trip_detail_screen.dart';
import 'package:food_user_application/features/pocket/presentation/screens/payout_history_screen.dart';
import 'package:food_user_application/features/support/presentation/screens/help_screen.dart';
import 'package:food_user_application/features/support/presentation/screens/support_ticket_screen.dart';
import 'router_notifier.dart';

/// The root navigator, for UI that has to be shown from outside the widget tree
/// (e.g. the decline-reason sheet after a notification action).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  final routerNotifier = ref.watch(routerNotifierProvider);
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    debugLogDiagnostics: true,
    refreshListenable: routerNotifier,
    redirect: routerNotifier.redirect,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/main', builder: (context, state) => const MainScreen()),
      GoRoute(
        path: '/driver-details',
        builder: (context, state) => const DriverDetailsScreen(),
      ),
      GoRoute(
        path: '/driver-id-card',
        builder: (context, state) => const DriverIdCardScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      // Customer chat for an order, reached by tapping a chat push
      // notification.
      GoRoute(
        path: '/chat/:orderId',
        builder: (context, state) =>
            ChatOrderLoader(orderId: state.pathParameters['orderId'] ?? ''),
      ),
      GoRoute(
        path: '/refer-earn',
        builder: (context, state) => const ReferEarnScreen(),
        routes: [
          GoRoute(
            path: 'ticket',
            builder: (context, state) => const ReferralTicketResultScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/phone-login',
        builder: (context, state) => const PhoneLoginScreen(),
      ),
      GoRoute(
        path: '/otp-verify',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is FirebaseOtpArgs) {
            return OtpVerifyScreen(
              phone: extra.phone,
              firebase: extra.verification,
              autoCredential: extra.autoCredential,
            );
          }
          return OtpVerifyScreen(phone: extra as String? ?? '');
        },
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) =>
            RegistrationScreen(phone: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/account-status',
        builder: (context, state) => const AccountStatusScreen(),
      ),
      GoRoute(
        path: '/order-details',
        builder: (context, state) => const OrderDetailScreen(),
      ),
      GoRoute(
        path: '/trip-details',
        builder: (context, state) => TripDetailScreen(
          trip: state.extra as Map<String, dynamic>? ?? const {},
        ),
      ),
      GoRoute(
        path: '/payout-history',
        builder: (context, state) => const PayoutHistoryScreen(),
      ),
      GoRoute(
        path: '/my-ratings',
        builder: (context, state) => const MyRatingsScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpScreen(),
        routes: [
          GoRoute(
            path: 'ticket',
            builder: (context, state) => const SupportTicketScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Route not found: ${state.error}'))),
  );
});
