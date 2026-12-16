import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/features/main/presentation/screens/main_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/core/error/result.dart';
import 'package:food_user_application/features/notifications/data/notifications_repository.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:food_user_application/core/utils/safe_map_camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_user_application/core/constants/map_styles.dart';
import 'package:food_user_application/core/constants/app_constants.dart';
import 'package:food_user_application/core/utils/map_launcher.dart';
import 'package:food_user_application/core/utils/polyline_decoder.dart';
import 'package:food_user_application/core/services/device_readiness_service.dart';
import 'package:food_user_application/core/services/location_service.dart';
import 'package:food_user_application/features/profile/presentation/screens/delivery_readiness_screen.dart';
import 'package:food_user_application/core/services/haptic_service.dart';
import 'package:food_user_application/core/services/sound_service.dart';
import 'package:food_user_application/features/auth/application/auth_controller.dart';
import 'package:food_user_application/features/auth/application/auth_state.dart';
import 'package:food_user_application/features/orders/presentation/widgets/otp_bottom_sheet.dart';
import 'package:food_user_application/features/orders/application/orders_controller.dart';
import 'package:food_user_application/features/orders/application/orders_state.dart';
import 'package:food_user_application/features/orders/data/models/delivery_order.dart';
import 'package:food_user_application/features/orders/data/orders_repository.dart';
import 'package:food_user_application/features/orders/presentation/widgets/collect_payment_sheet.dart';
import 'package:food_user_application/features/orders/application/active_trip_visibility_controller.dart';
import 'package:food_user_application/features/profile/application/availability_controller.dart';
import 'package:food_user_application/features/settings/application/business_settings_controller.dart';
import 'package:food_user_application/features/support/data/support_repository.dart';
import 'package:food_user_application/features/wallet/data/wallet_repository.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/core/utils/rider_marker.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/refer_earn/application/referral_controller.dart';
import 'package:food_user_application/features/chat/presentation/widgets/order_chat_entry.dart';
import 'package:food_user_application/features/chat/application/order_chat_inbox.dart';
import 'package:food_user_application/features/permissions/presentation/permission_setup_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/features/orders/presentation/widgets/restaurant_status_chip.dart';
import 'package:url_launcher/url_launcher.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen>
    with SingleTickerProviderStateMixin {
  bool _showReferEarn = true;
  // The top panel scrolls when several orders make it taller than the screen.
  final ScrollController _panelScroll = ScrollController();
  // Per order: one delivery's pending call never disables another's buttons.
  final Set<String> _actionLoadingIds = {};
  bool _togglingAvailability = false;
  bool _emergencyLoading = false;

  Map<String, dynamic>? _earningsSummary;
  bool _earningsLoading = true;

  static const Color _onlineGreen = Color(0xFFF20D16); // brand red (was green)

  BitmapDescriptor? _bikeMarkerIcon;
  GoogleMapController? _mapController;
  final ValueNotifier<Position?> _positionNotifier = ValueNotifier<Position?>(
    null,
  );
  Position? get _currentPosition => _positionNotifier.value;
  set _currentPosition(Position? pos) => _positionNotifier.value = pos;
  StreamSubscription<Position>? _positionSub;

  List<LatLng> _routePoints = [];
  LatLng? _routeDestination;
  String? _routeKey;
  Timer? _routeRefreshTimer;
  StreamSubscription<Map<String, dynamic>>? _fcmReceivedSub;
  StreamSubscription<void>? _chatTapSub;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();

    _loadEarnings();
    _loadMarkerIcon();
    _initMapPosition();
    _loadUnreadCount();
    _listenForFcmNotifications();
    _positionSub = ref.read(locationServiceProvider).positionStream.listen((
      pos,
    ) {
      if (mounted) _currentPosition = pos;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await PermissionSetupScreen.showIfNeeded(context);
      // A location grant made on that screen lets the map preview get a fix.
      if (mounted) _initMapPosition();
    });
  }

  /// Offered when going online with something outstanding that will cost the
  /// rider orders.
  Future<void> _promptDeviceReadiness() async {
    if (!Platform.isAndroid) return;
    if (!await DeviceReadinessService.hasBlockingIssues()) return;
    if (!mounted) return;

    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('You may miss orders'),
        content: const Text(
          'Your phone is set to stop this app running in the background. '
          'Orders can stop reaching you without any warning.\n\n'
          'It takes about a minute to fix.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            // Dialog actions get unbounded width; the theme's infinite minimum
            // fails there.
            style: ElevatedButton.styleFrom(minimumSize: const Size(88, 40)),
            child: const Text('Fix now'),
          ),
        ],
      ),
    );

    if (open == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const DeliveryReadinessScreen()),
      );
    }
  }

  Future<void> _loadUnreadCount() async {
    final result = await ref
        .read(notificationsRepositoryProvider)
        .getInbox(limit: 1);
    if (!mounted) return;
    result.when(
      success: (data) => setState(() {
        _unreadNotificationCount = (data['unreadCount'] as num?)?.toInt() ?? 0;
      }),
      failure: (_) {},
    );
  }

  void _listenForFcmNotifications() {
    final fcmService = ref.read(fcmServiceProvider);
    _fcmReceivedSub = fcmService.onNotificationReceived.listen((data) {
      _loadUnreadCount();
      if (data['type'] == 'referral_bonus') {
        _showReferralBonusCelebration(data['amount']?.toString() ?? '');
        ref.read(referralControllerProvider.notifier).refreshStats();
        _loadEarnings(); // Refresh wallet/earnings
      } else if (data['type'] == 'bonus_credited') {
        // Admin-credited bonus (the only bonus push the backend sends).
        _loadEarnings();
      }
    });

    // Tapping a chat notification: open that order's chat.
    _chatTapSub = fcmService.onChatTap.listen((_) => _openPendingChat());
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPendingChat());

    // Start counting unread order-chat messages (badge + "new message"
    // snackbar) for as long as the rider is signed in.
    if (AppConstants.chatEnabled) ref.read(orderChatInboxProvider);
  }

  void _openPendingChat() {
    if (!mounted) return;
    final orderId = ref.read(fcmServiceProvider).takePendingChatOrderId();
    if (orderId == null || !AppConstants.chatEnabled) return;
    context.push('/chat/$orderId');
  }

  void _showReferralBonusCelebration(String amount) {
    if (!mounted) return;

    // Play sound and haptic
    SoundService.playEffect('refferticketcomeout.mp3');
    HapticService.heavy();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        title: Column(
          children: [
            Icon(Icons.celebration, color: Colors.amber, size: 48.sp),
            SizedBox(height: 12.h),
            Text(
              'Referral Bonus!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24.sp),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Text(
          amount.trim().isEmpty
              ? 'You just earned a bonus for a successful referral!'
              : 'You just earned ₹$amount for a successful referral!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16.sp, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Awesome!',
              style: TextStyle(color: Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadMarkerIcon() async {
    try {
      _bikeMarkerIcon = await RiderMarker.load();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Failed to load map marker: $e');
    }
  }

  Future<void> _initMapPosition() async {
    final locationService = ref.read(locationServiceProvider);
    if (locationService.lastPosition != null) {
      if (mounted) {
        setState(() => _currentPosition = locationService.lastPosition);
      }
      return;
    }
    if (locationService.isTracking) return;

    final permission = await Geolocator.checkPermission();
    final isGranted =
        permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
    if (!isGranted || !mounted) return;

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      locationService.lastPosition = pos;
      if (mounted) setState(() => _currentPosition = pos);
    } catch (_) {
      // No fix available yet — the placeholder stays until tracking starts.
    }
  }

  @override
  void dispose() {
    _routeRefreshTimer?.cancel();
    _positionSub?.cancel();
    _positionNotifier.dispose();
    _fcmReceivedSub?.cancel();
    _chatTapSub?.cancel();
    _panelScroll.dispose();
    super.dispose();
  }

  void _maybeFetchRoute(DeliveryOrder order) {
    final navigateToRestaurant =
        order.currentPhase == 'en_route_to_pickup' ||
        order.currentPhase == 'at_pickup';
    final target = navigateToRestaurant ? 'restaurant' : 'customer';
    final key = '${order.id}::$target';
    if (key == _routeKey) return;
    _routeKey = key;
    _fetchRoute(order, target);

    _routeRefreshTimer?.cancel();
    _routeRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final ordersState = ref.read(ordersControllerProvider);
      if (ordersState is OrdersLoaded && ordersState.hasActiveOrder) {
        _fetchRoute(ordersState.currentOrder!, target);
      }
    });
  }

  Future<void> _fetchRoute(DeliveryOrder order, String target) async {
    final pos = ref.read(locationServiceProvider).lastPosition;
    if (pos == null) return;
    final result = await ref
        .read(ordersRepositoryProvider)
        .getRoute(
          order.id,
          lat: pos.latitude,
          lng: pos.longitude,
          target: target,
          destination: target == 'restaurant'
              ? order.restaurant.location
              : order.deliveryAddress.location,
        );
    if (!mounted) return;
    result.when(
      success: (data) {
        final encoded = data['polyline'] as String?;
        final points = (encoded != null && encoded.isNotEmpty)
            ? decodePolyline(encoded)
            : <LatLng>[];
        final destLoc = target == 'restaurant'
            ? order.restaurant.location
            : order.deliveryAddress.location;
        final destination = destLoc != null
            ? LatLng(destLoc.lat, destLoc.lng)
            : (points.isNotEmpty ? points.last : null);
        setState(() {
          _routePoints = points;
          _routeDestination = destination;
        });
        final controller = _mapController;
        if (destination != null && controller != null) {
          unawaited(
            controller
                .animateCameraSafe(
                  CameraUpdate.newLatLngBounds(
                    _boundsFor(
                      LatLng(pos.latitude, pos.longitude),
                      destination,
                    ),
                    80,
                  ),
                )
                .then((ok) {
                  if (!ok && _mapController == controller) {
                    _mapController = null;
                  }
                }),
          );
        }
      },
      failure: (_) {},
    );
  }

  LatLngBounds _boundsFor(LatLng a, LatLng b) {
    return LatLngBounds(
      southwest: LatLng(
        a.latitude < b.latitude ? a.latitude : b.latitude,
        a.longitude < b.longitude ? a.longitude : b.longitude,
      ),
      northeast: LatLng(
        a.latitude > b.latitude ? a.latitude : b.latitude,
        a.longitude > b.longitude ? a.longitude : b.longitude,
      ),
    );
  }

  void _clearRoute() {
    _routeRefreshTimer?.cancel();
    _routeRefreshTimer = null;
    _routeKey = null;
    if (_routePoints.isNotEmpty || _routeDestination != null) {
      setState(() {
        _routePoints = [];
        _routeDestination = null;
      });
    }
  }

  Future<void> _loadEarnings() async {
    final result = await ref
        .read(walletRepositoryProvider)
        .getEarnings(period: 'today');
    if (!mounted) return;
    result.when(
      success: (data) => setState(() {
        _earningsSummary = data['summary'] as Map<String, dynamic>?;
        _earningsLoading = false;
      }),
      failure: (_) => setState(() => _earningsLoading = false),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runAction(
    String orderId,
    Future<Result<DeliveryOrder, AppError>> Function() call,
  ) async {
    if (_actionLoadingIds.contains(orderId) || !mounted) return;
    setState(() => _actionLoadingIds.add(orderId));
    final result = await call();
    if (mounted) setState(() => _actionLoadingIds.remove(orderId));
    result.when(success: (_) {}, failure: (error) => _showSnack(error.message));
  }

  /// Completes a delivery from the home card and says how long it took.
  Future<void> _completeFromHome(String orderId) async {
    final controller = ref.read(ordersControllerProvider.notifier);
    var ok = false;
    await _runAction(orderId, () async {
      final r = await controller.completeOrder(orderId);
      ok = r.maybeWhen(success: (_) => true, orElse: () => false);
      return r;
    });
    if (!ok || !mounted) return;
    final took = controller.lastDeliveredLabel;
    _showSnack(took == null ? 'Order completed' : 'Order completed · $took');
  }

  ({String label, IconData icon, Future<void> Function() action})? _actionFor(
    DeliveryOrder order,
  ) {
    final controller = ref.read(ordersControllerProvider.notifier);
    switch (order.currentPhase) {
      case 'en_route_to_pickup':
        return (
          label: 'Reached Pickup',
          icon: Icons.storefront_outlined,
          action: () =>
              _runAction(order.id, () => controller.reachedPickup(order.id)),
        );
      case 'at_pickup':
        return (
          label: 'Confirm Pickup',
          icon: Icons.check_circle_outline,
          action: () =>
              _runAction(order.id, () => controller.confirmPickup(order.id)),
        );
      case 'en_route_to_delivery':
        return (
          label: 'Reached Drop',
          icon: Icons.flag_outlined,
          action: () =>
              _runAction(order.id, () => controller.reachedDrop(order.id)),
        );
      case 'at_drop':
        if (order.dropOtpRequired && !order.dropOtpVerified) {
          return (
            label: 'Verify OTP',
            icon: Icons.password_outlined,
            action: () => _promptDropOtp(order),
          );
        }
        if (!order.isPaid) {
          return (
            label: 'Collect Payment',
            icon: Icons.payments_outlined,
            action: () => _showCollectPaymentSheet(order),
          );
        }
        return (
          label: 'Complete Delivery',
          icon: Icons.done_all_rounded,
          action: () => _completeFromHome(order.id),
        );
      default:
        return null;
    }
  }

  Future<void> _promptDropOtp(DeliveryOrder order) async {
    final controller = ref.read(ordersControllerProvider.notifier);
    final otp = await showOtpBottomSheet(
      context,
      customerName: order.customerName,
    );
    if (otp == null || otp.length != 4 || !mounted) return;
    final result = await controller.verifyDropOtp(order.id, otp);
    result.when(success: (_) {}, failure: (error) => _showSnack(error.message));
  }

  Future<void> _showCollectPaymentSheet(DeliveryOrder order) async {
    final collected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CollectPaymentSheet(order: order),
    );
    if (collected == true && mounted) {
      await _completeFromHome(order.id);
    }
  }

  Future<void> _callCustomer(DeliveryOrder order) async {
    if (order.customerPhone.isEmpty) return;
    await _dial(order.customerPhone);
  }

  Future<void> _dial(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);
    final subTextColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

    final isOnline = ref.watch(availabilityControllerProvider);
    // Offers arriving don't change this screen; only the rider's deliveries.
    final ordersState = ref
        .watch(ordersControllerProvider.select(ActiveOrdersView.new))
        .state;
    final authState = ref.watch(authControllerProvider);
    final partnerName = authState is AuthAuthenticated
        ? authState.user.name
        : '';

    ref.listen<OrdersState>(ordersControllerProvider, (previous, next) {
      if (previous is OrdersLoaded && next is OrdersLoaded) {
        if (previous.hasActiveOrder && !next.hasActiveOrder) {
          // Order was completed or cancelled
          _loadEarnings();
          _clearRoute();
        } else if (next.activeOrders.length < previous.activeOrders.length) {
          // One of several deliveries was completed/cancelled
          _loadEarnings();
        } else if (previous.hasActiveOrder &&
            next.hasActiveOrder &&
            previous.currentOrder!.currentPhase !=
                next.currentOrder!.currentPhase &&
            next.currentOrder!.currentPhase == 'delivered') {
          // Order was delivered
          _loadEarnings();
        }
      }
      if (next is OrdersLoaded && next.hasActiveOrder) {
        final prevOrder = previous is OrdersLoaded
            ? previous.currentOrder
            : null;
        if (prevOrder?.id != next.currentOrder!.id ||
            prevOrder?.currentPhase != next.currentOrder!.currentPhase) {
          _maybeFetchRoute(next.currentOrder!);
        }
      } else if (next is OrdersLoaded) {
        _clearRoute();
      }
    });

    final hasActiveOrder =
        ordersState is OrdersLoaded && ordersState.hasActiveOrder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: ValueListenableBuilder<Position?>(
              valueListenable: _positionNotifier,
              builder: (context, _, _) =>
                  _buildMapPreview(isDarkMode, isOnline, hasActiveOrder),
            ),
          ),
          Align(
            // Landscape: dock the panel to the left so the map, its controls
            // and the refer button stay visible on the right.
            alignment: context.isLandscape
                ? Alignment.topLeft
                : Alignment.topCenter,
            // The panel may grow with its content but stops above the floating
            // bottom nav bar; past that it scrolls inside.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                // Tablets: keep the panel a readable width instead of
                // stretching it across the whole map.
                maxWidth: context.isLandscape
                    ? (context.screenWidth * 0.6).clamp(320.0, 720.0)
                    : 720,
                maxHeight:
                    (MediaQuery.sizeOf(context).height -
                            MediaQuery.paddingOf(context).bottom -
                            120.h)
                        .clamp(120.0, double.infinity),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? const Color(0xE6161925)
                      : Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32.r),
                    bottomRight: Radius.circular(32.r),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: SafeArea(
                  bottom: false,
                  child: Scrollbar(
                    controller: _panelScroll,
                    child: SingleChildScrollView(
                      controller: _panelScroll,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeader(textColor, subTextColor, partnerName),
                          SizedBox(height: 20.h),
                          _buildOnlineToggle(isOnline),
                          SizedBox(height: 16.h),
                          _buildEarningsAndOrdersRow(theme),
                          if (isOnline) ...[
                            if (ordersState is OrdersLoaded &&
                                ordersState.hasActiveOrder) ...[
                              SizedBox(height: 24.h),
                              ..._buildOrdersSection(
                                theme,
                                isDarkMode,
                                textColor,
                                subTextColor,
                                ordersState,
                              ),
                            ],
                          ] else ...[
                            SizedBox(height: 24.h),
                            _buildOfflinePrompt(
                              theme,
                              isDarkMode,
                              textColor,
                              subTextColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_showReferEarn) _buildReferEarnFab(),
        ],
      ),
    );
  }

  List<Widget> _buildOrdersSection(
    ThemeData theme,
    bool isDarkMode,
    Color textColor,
    Color? subTextColor,
    OrdersState ordersState,
  ) {
    if (ordersState is OrdersLoading || ordersState is OrdersInitial) {
      return [
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24.h),
            child: CircularProgressIndicator(color: theme.primaryColor),
          ),
        ),
      ];
    }
    if (ordersState is OrdersError) {
      return [_buildOrdersErrorCard(theme, textColor, ordersState.message)];
    }
    if (ordersState is OrdersLoaded) {
      final order = ordersState.currentOrder;
      if (order != null && ordersState.hasMultipleActiveOrders) {
        // Rider holds several deliveries: one card per order, focused first.
        final others = ordersState.activeOrders.where((o) => o.id != order.id);
        return [
          Row(
            children: [
              Flexible(
                child: Text(
                  'Active Orders (${ordersState.activeOrders.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          for (final o in [order, ...others]) ...[
            SizedBox(height: 12.h),
            _buildCurrentOrderCard(
              theme,
              isDarkMode,
              textColor,
              subTextColor,
              o,
            ),
          ],
        ];
      }
      if (order != null) {
        return [
          _buildCurrentOrderHeader(textColor, order),
          SizedBox(height: 12.h),
          _buildCurrentOrderCard(
            theme,
            isDarkMode,
            textColor,
            subTextColor,
            order,
          ),
        ];
      }
      return const [];
    }
    return const [];
  }

  Widget _buildOrdersErrorCard(
    ThemeData theme,
    Color textColor,
    String message,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 28.sp,
          ),
          SizedBox(height: 10.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: textColor, fontSize: 13.sp),
          ),
          SizedBox(height: 12.h),
          TextButton(
            onPressed: () =>
                ref.read(ordersControllerProvider.notifier).refreshAll(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    Color textColor,
    Color? subTextColor,
    String partnerName,
  ) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning,'
        : (hour < 17 ? 'Good Afternoon,' : 'Good Evening,');
    final displayName = partnerName.isNotEmpty ? partnerName : 'Partner';

    return Row(
      children: [
        Expanded(
          // Tapping the greeting / name opens the rider's own details.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push('/driver-details'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(fontSize: 13.sp, color: subTextColor),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text('👋', style: TextStyle(fontSize: 18.sp)),
                  ],
                ),
              ],
            ),
          ),
        ),
        _buildHeaderIcon(
          Icons.report_problem_outlined,
          _showEmergencyHelpBottomSheet,
        ),
        _buildHeaderIcon(
          Icons.assignment_ind_outlined,
          () => context.push('/driver-id-card'),
        ),
        _buildHeaderIcon(
          Icons.notifications_none_rounded,
          () => context.push('/notifications').then((_) => _loadUnreadCount()),
          _unreadNotificationCount,
        ),
      ],
    );
  }

  Widget _buildHeaderIcon(
    IconData icon,
    VoidCallback onTap, [
    int unreadCount = 0,
  ]) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(left: 8.w),
        width: 44.r,
        height: 44.r,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.black, size: 22.sp),
            if (unreadCount > 0)
              Positioned(
                top: 8.h,
                right: 8.w,
                child: Container(
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.sp,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineToggle(bool isOnline) {
    return GestureDetector(
      onTap: () async {
        if (_togglingAvailability) return;
        HapticService.light();
        setState(() => _togglingAvailability = true);
        final result = await ref
            .read(availabilityControllerProvider.notifier)
            .toggle();
        if (!mounted) return;
        setState(() => _togglingAvailability = false);
        result.when(
          success: (_) {
            if (ref.read(availabilityControllerProvider)) {
              _promptDeviceReadiness();
            }
          },
          failure: (error) => _showSnack(error.message),
        );
      },
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 52.h,
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              decoration: BoxDecoration(
                color: isOnline ? _onlineGreen : Colors.grey[500],
                borderRadius: BorderRadius.circular(26.r),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: AnimatedAlign(
                        duration: const Duration(milliseconds: 250),
                        alignment: isOnline
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isOnline) ...[
                              Container(
                                width: 6.r,
                                height: 6.r,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 8.w),
                            ],
                            Text(
                              isOnline ? 'ONLINE' : 'OFFLINE',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.sp,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 250),
                    alignment: isOnline
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.bolt_rounded,
                        color: isOnline ? _onlineGreen : Colors.grey[500],
                        size: 22.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsAndOrdersRow(ThemeData theme) {
    // Null when the request failed: shown as "—", not as a real ₹0.00 / 0.
    final totalEarnings = (_earningsSummary?['totalEarnings'] as num?)
        ?.toDouble();
    final totalOrders = (_earningsSummary?['totalOrders'] as num?)?.toInt();

    // Tapping a tile opens its section: earnings → Wallet tab, orders →
    // History.
    void openTab(int index) =>
        ref.read(mainTabIndexProvider.notifier).setIndex(index);

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openTab(1),
            child: Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6EF),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(6.r),
                    decoration: const BoxDecoration(
                      color: Color(0xFFC8E6D9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.green,
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Today's Earning",
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        _earningsLoading
                            ? SizedBox(
                                height: 20.h,
                                width: 20.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '₹${totalEarnings?.toStringAsFixed(2) ?? ' —'}',
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openTab(2),
            child: Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2E6),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(6.r),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFD9B8),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.shopping_bag_rounded,
                      color: Colors.orange,
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Today's Orders",
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        _earningsLoading
                            ? SizedBox(
                                height: 20.h,
                                width: 20.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                '${totalOrders ?? '—'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReferEarnFab() {
    return Positioned(
      right: -10.w,
      bottom: 110.h + MediaQuery.paddingOf(context).bottom,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 35.r),
            child: GestureDetector(
              onTap: () {
                HapticService.light();
                context.push('/refer-earn');
              },
              child: Image.asset(
                'assets/image/refer.png',
                width: 90.r,
                height: 90.r,
              ),
            ),
          ),
          Positioned(
            right: 23,
            top: 5.r,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticService.light();
                setState(() => _showReferEarn = false);
                Future.delayed(const Duration(seconds: 30), () {
                  if (mounted) {
                    setState(() => _showReferEarn = true);
                  }
                });
              },
              child: Container(
                padding: EdgeInsets.all(4.r),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close, color: Colors.white, size: 14.sp),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentOrderHeader(Color textColor, DeliveryOrder order) {
    final distanceLabel = order.tripDistanceKm != null
        ? '${order.tripDistanceKm!.toStringAsFixed(1)} km away'
        : '';
    return Row(
      children: [
        Expanded(
          child: Text(
            'Current Order',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
        if (distanceLabel.isNotEmpty) ...[
          Icon(Icons.place_outlined, size: 14.sp, color: Colors.grey[500]),
          SizedBox(width: 4.w),
          Text(
            distanceLabel,
            maxLines: 1,
            style: TextStyle(fontSize: 12.sp, color: Colors.grey[500]),
          ),
        ],
      ],
    );
  }

  /// Order id, what is in the bag and a way into the full details screen.
  Widget _buildOrderSummaryStrip(
    ThemeData theme,
    Color textColor,
    Color? subTextColor,
    DeliveryOrder order,
  ) {
    final itemCount = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final itemsText = order.items
        .map((i) => '${i.quantity} × ${i.name}')
        .join(', ');
    final note = (order.deliveryInstructions ?? '').trim().isNotEmpty
        ? order.deliveryInstructions!.trim()
        : (order.cookingNote ?? '').trim();

    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: () {
        HapticService.light();
        ref.read(ordersControllerProvider.notifier).selectOrder(order.id);
        context.push('/order-details');
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: theme.primaryColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (order.isBeforePickup) ...[
                    RestaurantStatusChip(order: order),
                    SizedBox(height: 6.h),
                  ],
                  Text(
                    '#${order.orderCode}  •  $itemCount ${itemCount == 1 ? 'item' : 'items'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.sp,
                      color: textColor,
                    ),
                  ),
                  if (itemsText.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      itemsText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.sp, color: subTextColor),
                    ),
                  ],
                  if (note.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      'Note: $note',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontStyle: FontStyle.italic,
                        color: subTextColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              'Details ›',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.sp,
                color: theme.primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentOrderCard(
    ThemeData theme,
    bool isDarkMode,
    Color textColor,
    Color? subTextColor,
    DeliveryOrder order,
  ) {
    final action = _actionFor(order);
    final isActionLoading = _actionLoadingIds.contains(order.id);
    // Cash to take at the door: only the cash part of a wallet + cash order.
    final paymentLabel = order.isCashOnDelivery
        ? '₹${order.cashToCollect.toStringAsFixed(0)} COD'
        : '₹${order.total.toStringAsFixed(0)} Paid';
    final showTip =
        order.riderTip > 0 &&
        ref.watch(
          businessSettingsControllerProvider.select((s) => s.showEarning),
        );

    final bool showNavigate =
        order.currentPhase == 'en_route_to_pickup' ||
        order.currentPhase == 'at_pickup' ||
        order.currentPhase == 'en_route_to_delivery' ||
        order.currentPhase == 'at_drop';

    final bool navigateToRestaurant =
        order.currentPhase == 'en_route_to_pickup' ||
        order.currentPhase == 'at_pickup';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ref.read(ordersControllerProvider.notifier).selectOrder(order.id);
        ref.read(activeTripVisibilityControllerProvider.notifier).show();
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        Icons.trip_origin,
                        size: 14.sp,
                        color: theme.primaryColor,
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4.h),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(
                              4,
                              (i) => Container(
                                width: 2,
                                height: 4.h,
                                color: Colors.grey[350],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Icon(Icons.location_on, size: 16.sp, color: _onlineGreen),
                    ],
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.restaurant.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.sp,
                            color: textColor,
                          ),
                        ),
                        Text(
                          order.restaurant.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: subTextColor,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          order.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.sp,
                            color: textColor,
                          ),
                        ),
                        Text(
                          order.deliveryAddress.fullAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: subTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          paymentLabel,
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.sp,
                          ),
                        ),
                      ),
                      if (showTip) ...[
                        SizedBox(height: 6.h),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            'Tip ₹${order.riderTip.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w800,
                              fontSize: 11.sp,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            _buildOrderSummaryStrip(theme, textColor, subTextColor, order),
            SizedBox(height: 12.h),
            _buildLocationSharingStatus(),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: isActionLoading
                        ? null
                        : () {
                            HapticService.light();
                            action?.action();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: theme.primaryColor.withValues(
                        alpha: 0.5,
                      ),
                      elevation: 0,
                      minimumSize: Size(double.infinity, 48.h),
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                    ),
                    child: isActionLoading
                        ? SizedBox(
                            width: 20.r,
                            height: 20.r,
                            child: const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            action?.label ?? 'Processing…',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.sp,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ),
                if (showNavigate) ...[
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: () {
                      final point = navigateToRestaurant
                          ? order.restaurant.location
                          : order.deliveryAddress.location;
                      MapLauncher.navigateTo(
                        lat: point?.lat,
                        lng: point?.lng,
                        address: navigateToRestaurant
                            ? order.restaurant.mapsQuery
                            : order.deliveryAddress.mapsQuery,
                        context: context,
                      );
                    },
                    child: Container(
                      height: 48.h,
                      width: 48.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 18.sp,
                      ),
                    ),
                  ),
                ],
                SizedBox(width: 8.w),
                GestureDetector(
                  onTap: () => _callCustomer(order),
                  child: Container(
                    height: 48.h,
                    width: 48.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Icon(
                      Icons.call_rounded,
                      color: Colors.white,
                      size: 18.sp,
                    ),
                  ),
                ),
                // Order chat, while the order is active for this rider.
                if (canChatAbout(order)) ...[
                  SizedBox(width: 8.w),
                  Tooltip(
                    message: 'Chat with customer',
                    child: GestureDetector(
                      onTap: () => openOrderChat(context, order),
                      child: OrderChatUnreadBadge(
                        orderId: order.id,
                        child: Container(
                          height: 48.h,
                          width: 48.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C1C1E),
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Icon(
                            Icons.chat_bubble_rounded,
                            color: Colors.white,
                            size: 18.sp,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSharingStatus() {
    final isOnline = ref.watch(availabilityControllerProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.r,
          height: 8.r,
          decoration: BoxDecoration(
            color: isOnline ? _onlineGreen : Colors.grey,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6.w),
        Flexible(
          child: Text(
            isOnline ? 'Sharing live location' : 'Location sharing paused',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: isOnline ? _onlineGreen : Colors.grey,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOfflinePrompt(
    ThemeData theme,
    bool isDarkMode,
    Color textColor,
    Color? subTextColor,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Icon(
            Icons.pause_circle_outline_rounded,
            color: Colors.grey[400],
            size: 32.sp,
          ),
          SizedBox(height: 12.h),
          Text(
            "You're offline",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.sp,
              color: textColor,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Go online to start receiving delivery requests',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.sp, color: subTextColor),
          ),
        ],
      ),
    );
  }

  /// Builds the background map.
  Widget _buildMapPreview(bool isDarkMode, bool isOnline, bool hasActiveOrder) {
    if (hasActiveOrder) {
      // Trip is active: ActiveTripScreen is rendering full-screen on top.
      return Container(
        color: isDarkMode ? const Color(0xFF1E222D) : const Color(0xFFF5F7FB),
      );
    }

    final pos = _currentPosition;

    // OFFLINE: Static image (costs ~$2/1000 vs $7/1000 for Dynamic map)
    if (!isOnline) {
      if (pos == null) {
        // No GPS yet — just show the muted grey placeholder
        return Container(
          color: isDarkMode ? const Color(0xFF242f3e) : const Color(0xFFE8F2ED),
          child: Center(
            child: Icon(
              Icons.two_wheeler_rounded,
              size: 36,
              color: isDarkMode ? Colors.white38 : Colors.black38,
            ),
          ),
        );
      }
      // Use the Static Maps API — a simple image, no SDK map load
      final staticUrl = Uri(
        scheme: 'https',
        host: 'maps.googleapis.com',
        path: '/maps/api/staticmap',
        queryParameters: {
          'center': '${pos.latitude},${pos.longitude}',
          'zoom': '15',
          'size': '640x480',
          'scale': '2', // Retina quality
          'style': [
            'element:geometry|color:0xf5f5f5',
            'element:labels.icon|visibility:off',
            'feature:poi|visibility:off',
            'feature:transit|visibility:off',
            'feature:road|element:geometry|color:0xffffff',
            'feature:water|element:geometry|color:0xc9c9c9',
          ],
          'markers': 'color:blue|${pos.latitude},${pos.longitude}',
          'key': AppConstants.mapKey,
        },
      ).toString();

      return Image.network(
        staticUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => Container(
          color: isDarkMode ? const Color(0xFF242f3e) : const Color(0xFFE8F2ED),
        ),
      );
    }

    // ONLINE: Full interactive GoogleMap for live GPS tracking
    if (pos == null) {
      return Container(
        color: isDarkMode ? const Color(0xFF242f3e) : const Color(0xFFE8F2ED),
        child: Center(
          child: Icon(
            Icons.two_wheeler_rounded,
            size: 36.sp,
            color: isDarkMode ? Colors.white38 : Colors.black38,
          ),
        ),
      );
    }

    final authState = ref.read(authControllerProvider);
    final bool isBike =
        authState is AuthAuthenticated &&
        RiderMarker.usesBike(authState.user.vehicleType);
    final bool useCustomMarker = isBike && _bikeMarkerIcon != null;

    return SizedBox.expand(
      child: Stack(
        children: [
          GoogleMap(
            onMapCreated: (controller) => _mapController = controller,
            initialCameraPosition: CameraPosition(
              target: LatLng(pos.latitude, pos.longitude),
              zoom: 16,
            ),
            markers: {
              if (useCustomMarker)
                Marker(
                  markerId: const MarkerId('delivery_boy'),
                  position: LatLng(pos.latitude, pos.longitude),
                  icon: _bikeMarkerIcon!,
                  anchor: const Offset(0.5, 0.5),
                  rotation: RiderMarker.rotationFor(pos.heading),
                  flat: true,
                  zIndexInt: 2,
                ),
              if (_routeDestination != null)
                Marker(
                  markerId: const MarkerId('route_destination'),
                  position: _routeDestination!,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueRed,
                  ),
                ),
            },
            circles: {
              Circle(
                circleId: const CircleId('live_location_pulse'),
                center: LatLng(pos.latitude, pos.longitude),
                radius: 70,
                fillColor: const ui.Color.fromARGB(35, 250, 131, 57),
                strokeColor: const ui.Color.fromARGB(150, 41, 190, 30),
                strokeWidth: 2,
              ),
            },
            polylines: {
              if (_routePoints.length > 1)
                Polyline(
                  polylineId: const PolylineId('active_route'),
                  points: _routePoints,
                  color: Theme.of(context).primaryColor,
                  width: 5,
                ),
            },
            myLocationEnabled: !useCustomMarker,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            style: MapStyles.mutedGrey,
          ),
          Positioned(
            // Portrait: above the refer button.
            right: (context.isLandscape || context.screenHeight < 700)
                ? 16.w + (_showReferEarn ? 90.r : 0)
                : 16.w,
            bottom:
                ((context.isLandscape || context.screenHeight < 700)
                    ? 110.h
                    : 260.h) +
                MediaQuery.paddingOf(context).bottom,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () {
                    HapticService.light();
                    final pos = ref.read(locationServiceProvider).lastPosition;
                    if (pos != null && _mapController != null) {
                      // Zoom in fully to 18.0 for a close-up view
                      unawaited(
                        _mapController!.animateCameraSafe(
                          CameraUpdate.newLatLngZoom(
                            LatLng(pos.latitude, pos.longitude),
                            18.0,
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.my_location_rounded,
                      color: Colors.black87,
                      size: 22.sp,
                    ),
                  ),
                ),
                SizedBox(height: context.isLandscape ? 10.h : 16.h),
                GestureDetector(
                  onTap: () {
                    HapticService.light();
                    final ordersState = ref.read(ordersControllerProvider);
                    if (ordersState is OrdersLoaded &&
                        ordersState.hasActiveOrder) {
                      final order = ordersState.currentOrder!;
                      final navigateToRestaurant =
                          order.currentPhase == 'en_route_to_pickup' ||
                          order.currentPhase == 'at_pickup';
                      final point = navigateToRestaurant
                          ? order.restaurant.location
                          : order.deliveryAddress.location;
                      final address = navigateToRestaurant
                          ? order.restaurant.mapsQuery
                          : order.deliveryAddress.mapsQuery;
                      if (point != null || address.trim().isNotEmpty) {
                        MapLauncher.navigateTo(
                          lat: point?.lat,
                          lng: point?.lng,
                          address: address,
                          context: context,
                        );
                        return;
                      }
                    }

                    final pos = ref.read(locationServiceProvider).lastPosition;
                    if (pos != null && _mapController != null) {
                      _mapController!.animateCamera(
                        CameraUpdate.newCameraPosition(
                          CameraPosition(
                            target: LatLng(pos.latitude, pos.longitude),
                            zoom: 17,
                            bearing: pos.heading,
                            tilt: 45,
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.navigation_rounded,
                      color: Colors.blueAccent,
                      size: 22.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEmergencyHelpBottomSheet() async {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);

    if (_emergencyLoading) return;
    _emergencyLoading = true;
    final result = await ref.read(supportRepositoryProvider).getEmergencyHelp();
    _emergencyLoading = false;
    if (!mounted) return;
    final data = result.when(
      success: (d) => d,
      failure: (error) {
        _showSnack(error.message);
        return null;
      },
    );
    if (data == null || !mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            padding: EdgeInsets.all(20.w),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'EMERGENCY HELP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w900,
                            color: textColor,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.report_problem_outlined,
                        color: Colors.grey,
                        size: 20.sp,
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  _buildEmergencyOption(
                    icon: Icons.local_hospital_outlined,
                    iconColor: Colors.red,
                    title: 'Medical Emergency',
                    subtitle: 'Call an ambulance',
                    phone: data['medicalEmergency']?.toString(),
                    textColor: textColor,
                    theme: theme,
                  ),
                  _buildEmergencyOption(
                    icon: Icons.warning_amber_rounded,
                    iconColor: Colors.orange,
                    title: 'Accident Helpline',
                    subtitle: 'Report an accident',
                    phone: data['accidentHelpline']?.toString(),
                    textColor: textColor,
                    theme: theme,
                  ),
                  _buildEmergencyOption(
                    icon: Icons.shield_outlined,
                    iconColor: Colors.blue,
                    title: 'Contact Police',
                    subtitle: 'Nearest police support',
                    phone: data['contactPolice']?.toString(),
                    textColor: textColor,
                    theme: theme,
                  ),
                  _buildEmergencyOption(
                    icon: Icons.verified_user_outlined,
                    iconColor: Colors.green,
                    title: 'Insurance',
                    subtitle: 'Policy & claim help',
                    phone: data['insurance']?.toString(),
                    textColor: textColor,
                    theme: theme,
                  ),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmergencyOption({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Color textColor,
    required ThemeData theme,
    String? phone,
  }) {
    final hasPhone = phone != null && phone.isNotEmpty;
    return GestureDetector(
      onTap: hasPhone ? () => _dial(phone) : null,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    hasPhone ? phone : subtitle,
                    style: TextStyle(fontSize: 12.sp, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            if (hasPhone)
              Icon(Icons.call_outlined, color: Colors.grey[400], size: 18.sp),
          ],
        ),
      ),
    );
  }
}
