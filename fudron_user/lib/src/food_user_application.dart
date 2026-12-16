import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/src/presentation/branding/app_colors.dart';
import 'package:food_user_application/src/presentation/branding/app_theme.dart';
import 'package:food_user_application/src/presentation/branding/locale_provider.dart';
import 'package:food_user_application/src/presentation/branding/theme_color_provider.dart';
import 'package:food_user_application/src/presentation/branding/theme_provider.dart';
import 'package:food_user_application/src/presentation/navigation/app_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../generated/l10n/app_localizations.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_font_size.dart';
import 'core/utils/localizations.dart';
import 'di/activity_providers.dart';
import 'di/push_providers.dart';
import 'platform/notifications/push_service.dart';
import 'presentation/auth/viewmodels/auth_viewmodel.dart';
import 'presentation/navigation/home_first_back_button_dispatcher.dart';
import 'di/location_providers.dart';

class FoodUserApplication extends ConsumerStatefulWidget {
  const FoodUserApplication({super.key});

  @override
  ConsumerState<FoodUserApplication> createState() =>
      _FoodUserApplicationState();
}

class _FoodUserApplicationState extends ConsumerState<FoodUserApplication> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final HomeFirstBackButtonDispatcher _backButtonDispatcher =
      HomeFirstBackButtonDispatcher();

  @override
  void initState() {
    super.initState();
    // Push listeners are wired once for the app's lifetime.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final pushService = ref.read(pushServiceProvider);
      await pushService.initialize(
        onDeepLink: _handleDeepLink,
        onPermanentlyDenied: _showPermissionExplanationDialog,
      );

      final user = ref.read(authViewModelProvider).value;
      await pushService.performAppStartCheck(
        isLoggedIn: user != null,
        user: user,
      );
    });

    // Re-register the push token every time the app comes back to the
    // foreground (the restaurant app does the same).
    _lifecycle = AppLifecycleListener(
      onResume: () {
        final user = ref.read(authViewModelProvider).value;
        if (user != null) {
          ref.read(pushServiceProvider).registerToken(user: user);
        }
      },
      // Send queued screen views before the OS may suspend or kill us.
      onHide: _flushActivity,
      onPause: _flushActivity,
    );

    // Screen-view tracking: batched, signed-in only, flushed every ~30 s.
    final tracker = ref.read(activityTrackerProvider);
    tracker.setSignedIn(ref.read(authViewModelProvider).value != null);
    tracker.start();
    _routerDelegate = ref.read(routerProvider).routerDelegate
      ..addListener(_onRouteChanged);
  }

  late final AppLifecycleListener _lifecycle;
  late final GoRouterDelegate _routerDelegate;

  @override
  void dispose() {
    _routerDelegate.removeListener(_onRouteChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  void _flushActivity() => ref.read(activityTrackerProvider).flush();

  /// Records a `screen_view` named by the route pattern (e.g.
  /// `/orders/details/:id`), so ids never end up in the screen name.
  void _onRouteChanged() {
    try {
      final config = _routerDelegate.currentConfiguration;
      if (config.isEmpty || config.isError) return;
      final last = config.last;
      final pattern = last is ImperativeRouteMatch
          ? last.matches.fullPath
          : config.fullPath;
      ref
          .read(activityTrackerProvider)
          .recordScreen(pattern.isNotEmpty ? pattern : config.uri.path);
    } catch (_) {
      // Telemetry must never affect navigation.
    }
  }

  void _showPermissionExplanationDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.notifDisabledTitle),
        content: Text(ctx.l10n.notifDisabledMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.l10n.notifLater),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: Text(
              ctx.l10n.notifOpenSettings,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Routes an order push to the tracking screen.
  void _handleDeepLink(PushDeepLink link) {
    final orderId = link.trackableOrderId;
    if (!link.isOrderEvent || orderId == null || orderId.isEmpty) return;
    // Route is declared as /orders/track/:id — a path param, not a query.
    ref.read(routerProvider).push('/orders/track/$orderId');
  }

  @override
  Widget build(BuildContext context) {
    final goRouter = ref.watch(routerProvider);

    // Register the device against the account on login; unregister on logout so
    // the next user of the device is not targeted.
    ref.listen(authViewModelProvider, (previous, next) {
      final was = previous?.value?.id;
      final now = next.value?.id;
      if (was != now) {
        final tracker = ref.read(activityTrackerProvider);
        if (was != null || now == null) tracker.setSignedIn(false);
        if (now != null) {
          tracker.setSignedIn(true);
          // The first screen after login may have been shown before the session
          // landed here; record where the user is now.
          _onRouteChanged();
        }
      }
      if (was == now && now != null) return;
      final push = ref.read(pushServiceProvider);
      if (now != null) {
        push.registerToken(user: next.value);
      } else if (previous?.value != null && now == null) {
        push.unregisterToken();
      }
    });

    ref.watch(themeColorProvider);

    // Start resolving the user's coordinates at launch.
    final signedIn = ref.watch(authViewModelProvider).value != null;
    if (signedIn) ref.watch(userLatLngProvider);

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (context, child) => MaterialApp.router(
        title: AppConstants.title,
        scaffoldMessengerKey: _scaffoldMessengerKey,
        debugShowCheckedModeBanner: false,
        // Tap anywhere that is not itself interactive to dismiss the keyboard.
        builder: (context, child) {
          final l10n = AppLocalizations.of(context);
          setAppL10n(l10n);
          if (l10n != null) Intl.defaultLocale = l10n.localeName;
          return AppFontSize.lock(
            context,
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: child,
            ),
          );
        },
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: ref.watch(themeProvider),
        locale: ref.watch(localeProvider),
        supportedLocales: supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routeInformationProvider: goRouter.routeInformationProvider,
        routeInformationParser: goRouter.routeInformationParser,
        routerDelegate: goRouter.routerDelegate,
        backButtonDispatcher: _backButtonDispatcher,
      ),
    );
  }
}
