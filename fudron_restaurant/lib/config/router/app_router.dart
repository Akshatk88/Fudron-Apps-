import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/features/splash/presentation/views/splash_screen.dart';
import 'package:food_user_application/features/main_layout/presentation/views/main_layout_screen.dart';
import 'package:food_user_application/features/orders/presentation/views/orders_screen.dart';
import 'package:food_user_application/features/inventory/presentation/views/inventory_screen.dart';
import 'package:food_user_application/features/payouts/presentation/views/payouts_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/explore_screen.dart';
import 'package:food_user_application/features/notifications/presentation/views/notifications_screen.dart';
import 'package:food_user_application/features/profile/presentation/views/restaurant_status_screen.dart';
import 'package:food_user_application/features/profile/presentation/views/outlet_timings_screen.dart';
import 'package:food_user_application/features/onboarding/presentation/views/onboarding_screen.dart';
import 'package:food_user_application/features/auth/presentation/views/login_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/delivery_settings_screen.dart';
import 'package:food_user_application/features/orders/presentation/views/order_history_screen.dart';
import 'package:food_user_application/features/orders/presentation/views/order_details_screen.dart';
import 'package:food_user_application/features/orders/presentation/views/order_chat_screen.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/explore/presentation/views/complaints_screen.dart';
import 'package:food_user_application/features/regular_customers/presentation/regular_customers_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/support_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/feedback_screen.dart';
import 'package:food_user_application/features/profile/presentation/views/outlet_info_screen.dart';
import 'package:food_user_application/features/inventory/presentation/views/menu_categories_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/offers_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/create_coupon_screen.dart';
import 'package:food_user_application/features/explore/presentation/views/zone_setup_screen.dart';
import 'package:food_user_application/features/profile/presentation/views/bank_details_screen.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_controller.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';
import 'package:food_user_application/features/auth/presentation/views/application_status_screen.dart';
import 'package:food_user_application/features/registration/presentation/views/registration_screen.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/advertisements/presentation/views/advertisement_details_screen.dart';
import 'package:food_user_application/features/advertisements/presentation/views/advertisement_form_screen.dart';
import 'package:food_user_application/features/advertisements/presentation/views/advertisements_screen.dart';
import 'package:food_user_application/features/bulk_menu/presentation/views/bulk_menu_upload_screen.dart';
import 'package:food_user_application/features/legal/presentation/legal_page_screen.dart';

class _GoRouterRefreshNotifier extends ChangeNotifier {
  _GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (previous, next) => notifyListeners());
  }
}

const _publicRoutes = {
  '/',
  '/onboarding',
  '/login',
  '/register',
  '/application-status',
  '/legal/terms',
  '/legal/privacy',
};

/// Public so cross-cutting concerns (e.g. FCM notification-tap navigation) can
/// push routes without needing a `BuildContext` of their own.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _sectionANavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'sectionANav');
final GlobalKey<NavigatorState> _sectionBNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'sectionBNav');
final GlobalKey<NavigatorState> _sectionCNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'sectionCNav');
final GlobalKey<NavigatorState> _sectionDNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'sectionDNav');

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _GoRouterRefreshNotifier(ref);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState is AuthAuthenticated) {
        if (location == '/login' ||
            location == '/onboarding' ||
            location == '/') {
          return '/orders';
        }
        return null;
      }

      if (!_publicRoutes.contains(location)) {
        return '/login';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/legal/terms',
        builder: (context, state) =>
            const LegalPageScreen(pageKey: 'terms', title: 'Terms of Use'),
      ),
      GoRoute(
        path: '/legal/privacy',
        builder: (context, state) =>
            const LegalPageScreen(pageKey: 'privacy', title: 'Privacy Policy'),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        // extra: the verified phone, or {'phone', 'reapply': 'edit'|'fresh'}
        // from the rejected-application screen.
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map) {
            final reapply = extra['reapply']?.toString();
            return RegistrationScreen(
              initialPhone: extra['phone']?.toString() ?? '',
              reapplyMode: reapply == 'edit' || reapply == 'fresh'
                  ? reapply
                  : null,
            );
          }
          return RegistrationScreen(initialPhone: extra is String ? extra : '');
        },
      ),
      GoRoute(
        path: '/application-status',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ApplicationStatusScreen(
            status: extra?['status']?.toString() ?? 'pending',
            message:
                extra?['message']?.toString() ??
                'Your restaurant registration is pending approval.',
            phone: extra?['phone']?.toString() ?? '',
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayoutScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _sectionANavigatorKey,
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _sectionBNavigatorKey,
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (context, state) => const InventoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _sectionCNavigatorKey,
            routes: [
              GoRoute(
                path: '/payouts',
                builder: (context, state) => PayoutsScreen(
                  initialTab: (state.extra as String?) ?? 'invoices',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _sectionDNavigatorKey,
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/restaurant-status',
        builder: (context, state) => const RestaurantStatusScreen(),
      ),
      GoRoute(
        path: '/outlet-timings',
        builder: (context, state) => const OutletTimingsScreen(),
      ),
      GoRoute(
        path: '/delivery-settings',
        builder: (context, state) => const DeliverySettingsScreen(),
      ),
      GoRoute(
        path: '/order-history',
        builder: (context, state) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: '/order-details/:id',
        builder: (context, state) =>
            OrderDetailsScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order-chat/:id',
        builder: (context, state) => OrderChatScreen(
          orderId: state.pathParameters['id']!,
          initialOrder: state.extra is OrderModel
              ? state.extra as OrderModel
              : null,
          readOnly: state.uri.queryParameters['readOnly'] == '1',
        ),
      ),
      GoRoute(
        path: '/complaints',
        builder: (context, state) => ComplaintsScreen(
          initialTab: (state.extra as String?) ?? 'complaints',
        ),
      ),
      GoRoute(
        path: '/regular-customers',
        builder: (context, state) => const RegularCustomersScreen(),
      ),
      GoRoute(
        path: '/support',
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/feedback',
        builder: (context, state) => const FeedbackScreen(),
      ),
      // Advertisements (/food/restaurant/advertisements).
      GoRoute(
        path: '/advertisements',
        builder: (context, state) => const AdvertisementsScreen(),
      ),
      GoRoute(
        path: '/advertisements/new',
        builder: (context, state) => const AdvertisementFormScreen(),
      ),
      GoRoute(
        path: '/advertisements/:id',
        builder: (context, state) => AdvertisementDetailsScreen(
          id: state.pathParameters['id']!,
          initial: state.extra is AdvertisementModel
              ? state.extra as AdvertisementModel
              : null,
        ),
      ),
      GoRoute(
        path: '/advertisements/:id/edit',
        builder: (context, state) => state.extra is AdvertisementModel
            ? AdvertisementFormScreen(
                existing: state.extra as AdvertisementModel,
              )
            : AdvertisementFormScreen(adId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/outlet-info',
        // `?fssai=1` (FSSAI banner / notifications) opens the compliance sheet.
        builder: (context, state) => OutletInfoScreen(
          openFssaiEditor: state.uri.queryParameters['fssai'] == '1',
        ),
      ),
      GoRoute(
        path: '/menu-categories',
        builder: (context, state) => const MenuCategoriesScreen(),
      ),
      // Bulk menu import from one Excel file (/food/restaurant/bulk-menu).
      GoRoute(
        path: '/bulk-menu-upload',
        builder: (context, state) => const BulkMenuUploadScreen(),
      ),
      GoRoute(
        path: '/offers',
        builder: (context, state) => const OffersScreen(),
      ),
      GoRoute(
        path: '/create-coupon',
        builder: (context, state) => const CreateCouponScreen(),
      ),
      GoRoute(
        path: '/zone-setup',
        builder: (context, state) => const ZoneSetupScreen(),
      ),
      GoRoute(
        path: '/bank-details',
        builder: (context, state) => const BankDetailsScreen(),
      ),
    ],
  );
});
