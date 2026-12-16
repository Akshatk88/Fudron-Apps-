import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import '../../common_widgets/app_refresh_indicator.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:intl/intl.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../chat/viewmodels/chat_viewmodel.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../common_widgets/smart_image.dart';
import '../../coupons/viewmodels/coupons_viewmodel.dart';
import '../../home/viewmodels/banners_viewmodel.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/active_order_viewmodel.dart';
import '../viewmodels/order_tracking_viewmodel.dart';
import '../widgets/live_tracking_map.dart';
import '../widgets/order_cancelled_view.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  /// Guards the hand-off to the delivered screen.
  bool _navigatedToDelivered = false;

  bool _isThisOrder(OrderModel o) =>
      o.id == widget.orderId || o.orderNumber == widget.orderId;

  @override
  void initState() {
    super.initState();
    _tracking = ref.read(orderTrackingProvider.notifier);
    if (kDebugMode) {
      debugPrint(
        '[TRACKING] Tracking page opened for order: ${widget.orderId}',
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orderTrackingProvider.notifier).start(widget.orderId);
    });
  }

  late final OrderTrackingViewModel _tracking;

  @override
  void dispose() {
    _tracking.stop();
    super.dispose();
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.home);
    }
  }

  Future<void> _refresh() => ref.read(orderTrackingProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    ref.listen<OrderTrackingState>(orderTrackingProvider, (previous, next) {
      final order = next.order;
      if (order == null || !_isThisOrder(order)) return;

      if (!order.isActive) {
        ref.read(orderTrackingProvider.notifier).stop();
        ref.read(activeOrderViewModelProvider.notifier).fetchActiveOrder();

        if (mounted) {
          if (order.isCancelled) {
            // Stay here: build() swaps in the full cancelled view with the
            // reason, instead of dropping the user on Home.
            Haptics.error();
            return;
          } else if (order.isDelivered || order.orderStatus == 'completed') {
            if (_navigatedToDelivered) return;
            _navigatedToDelivered = true;
            AppSnackbar.success(
              context,
              context.l10n.trackingOrderDeliveredEnjoy,
              duration: const Duration(seconds: 4),
            );
            context.push('/orders/delivered/${order.id}');
            return;
          }

          context.go(RouteNames.home);
        }
      }
    });

    final state = ref.watch(orderTrackingProvider);
    final theme = Theme.of(context);

    // Still showing another order's leftovers: wait for this order to load
    // rather than render (or navigate on) the wrong one.
    final stale = state.order != null && !_isThisOrder(state.order!);
    if (stale) {
      return Scaffold(
        backgroundColor: theme.brightness == Brightness.dark
            ? AppColors.backgroundDark
            : const Color(0xFFF4F5F7),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final order = state.order;

    if (order != null && !order.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(orderTrackingProvider.notifier).stop();
          ref.read(activeOrderViewModelProvider.notifier).fetchActiveOrder();
          if (order.isCancelled) {
            return; // shown below by OrderCancelledView
          } else if (order.isDelivered || order.orderStatus == 'completed') {
            if (_navigatedToDelivered) return;
            _navigatedToDelivered = true;
            context.push('/orders/delivered/${order.id}');
          } else {
            context.go(RouteNames.home);
          }
        }
      });
    }

    if (order != null && order.isCancelled) {
      return OrderCancelledView(order: order);
    }

    final isDark = theme.brightness == Brightness.dark;
    final showOrangeHeader = !state.isLoading && order != null;

    final chatOpen = order != null && OrderChat.isOpenFor(order.orderStatus);
    final partnerChatOpen = order != null && chatOpen && order.hasChatPartner;
    final orderMongoId = order?.id ?? '';
    final restaurantUnread = orderMongoId.isNotEmpty
        ? ref.watch(
            orderChatUnreadProvider((
              orderMongoId: orderMongoId,
              peer: ChatPeer.restaurant,
            )),
          )
        : 0;
    final partnerUnread = orderMongoId.isNotEmpty
        ? ref.watch(
            orderChatUnreadProvider((
              orderMongoId: orderMongoId,
              peer: ChatPeer.driver,
            )),
          )
        : 0;

    final overlayStyle = showOrangeHeader
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          )
        : (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: theme.brightness == Brightness.dark
            ? AppColors.backgroundDark
            : const Color(0xFFF4F5F7),
        body: Column(
          children: [
            if (showOrangeHeader) ...[
              Container(
                height: MediaQuery.of(context).padding.top,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              _TrackingHeader(
                order: order,
                state: state,
                onBack: _goBack,
                onShare: () => _shareOrder(order),
              ),
            ],
            Expanded(
              child: SafeArea(
                top: !showOrangeHeader,
                child: state.isLoading && order == null
                    ? const SkeletonOrderTracking()
                    : order == null
                    ? _ErrorState(
                        message: state.error,
                        onRetry: _refresh,
                        onBack: _goBack,
                      )
                    : AppRefreshIndicator(
                        onRefresh: _refresh,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: _MapSection(order: order, state: state),
                            ),

                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                32,
                              ),
                              sliver: SliverList.list(
                                children: [
                                  if (state.dropOtp != null &&
                                      state.dropOtp!.isNotEmpty)
                                    _DropOtpCard(otp: state.dropOtp!),
                                  const _PromoBannerCarousel(),
                                  const _CouponCards(),
                                  if (order.hasRider)
                                    _DeliveryPartnerCard(
                                      partner: order.deliveryPartner!,
                                      statusLabel: order.statusLabel,
                                      onCall: () =>
                                          _dial(order.deliveryPartner!.phone),
                                      onChat: partnerChatOpen
                                          ? () => _openChat(
                                              order,
                                              ChatPeer.driver,
                                            )
                                          : null,
                                      chatUnread: partnerUnread,
                                    ),
                                  if (order.restaurantName.isNotEmpty)
                                    _RestaurantCard(
                                      order: order,
                                      onCall: order.restaurantPhone.isEmpty
                                          ? null
                                          : () => _dial(order.restaurantPhone),
                                      onChat: chatOpen
                                          ? () => _openChat(
                                              order,
                                              ChatPeer.restaurant,
                                            )
                                          : null,
                                      chatUnread: restaurantUnread,
                                    ),
                                  const _SafetyCard(),
                                  _DeliveryDetailsCard(order: order),
                                  _OrderSummaryCard(order: order),
                                  _StatusTimelineCard(order: order),
                                  // Cancel is offered only while the backend
                                  // still allows it (before the food is on its
                                  // way).
                                  if (order.canCancel)
                                    _CancelButton(onCancel: _confirmCancel),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel() async {
    Haptics.medium();
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        // Scrolls when the keyboard is up on a short phone.
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(context.l10n.trackingCancelOrderQuestion),
        content: TextField(
          controller: reason,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: context.l10n.trackingReasonOptional,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.trackingKeepOrder),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6464),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              context.l10n.trackingCancelOrder,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final err = await ref
        .read(orderTrackingProvider.notifier)
        .cancel(reason: reason.text.trim());
    if (!mounted) return;
    if (err != null) {
      AppSnackbar.error(context, err);
    } else {
      AppSnackbar.success(context, context.l10n.trackingOrderCancelled);
    }
  }

  /// Opens [peer]'s conversation of this order (restaurant OR delivery partner
  /// — they never mix).
  void _openChat(OrderModel order, ChatPeer peer) {
    Haptics.light();
    ref
        .read(
          orderChatUnreadProvider((
            orderMongoId: order.id,
            peer: peer,
          )).notifier,
        )
        .clear();
    context.push(RouteNames.chat, extra: ChatArgs.forOrder(order, peer));
  }

  Future<void> _dial(String phone) async {
    Haptics.light();
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      AppSnackbar.error(context, context.l10n.trackingCouldNotOpenDialer);
    }
  }

  void _shareOrder(OrderModel order) {
    Haptics.light();
    final id = order.orderNumber.isNotEmpty ? order.orderNumber : order.id;
    final l10n = context.l10n;
    final parts = [
      order.restaurantName.isEmpty
          ? l10n.trackingShareMyOrder
          : l10n.trackingShareMyOrderFrom(order.restaurantName),
      if (order.statusLabel.isNotEmpty)
        l10n.trackingShareStatus(order.statusLabel),
      if (order.etaLabel != null) order.etaLabel!,
      if (id.isNotEmpty) l10n.trackingShareOrderId(id),
    ];
    SharePlus.instance.share(ShareParams(text: parts.join('\n')));
  }
}

// header + map

class _TrackingHeader extends StatelessWidget {
  final OrderModel order;
  final OrderTrackingState state;
  final VoidCallback onBack;
  final VoidCallback onShare;

  const _TrackingHeader({
    required this.order,
    required this.state,
    required this.onBack,
    required this.onShare,
  });

  String _displayStatusText(BuildContext context) {
    if (order.isDelivered) return context.l10n.statusDelivered;
    if (order.isCancelled) return order.statusLabel;
    final eta = order.etaLabel;
    final isCalculating =
        order.eta.source == 'unavailable' && order.promisedBy == null;
    if (eta != null && !isCalculating) {
      return eta;
    }
    if (order.isAwaitingAcceptance || order.dispatchStatus == 'searching') {
      return context.l10n.trackingWaitingForDeliveryPartner;
    }
    return order.statusLabel;
  }

  @override
  Widget build(BuildContext context) {
    final showGif = order.isActive;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CircleButton(icon: Icons.arrow_back_rounded, onTap: onBack),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    order.restaurantName.isEmpty
                        ? context.l10n.trackingYourOrder
                        : order.restaurantName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              _CircleButton(icon: Icons.share_outlined, onTap: onShare),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  _displayStatusText(context),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                if (showGif) const _DeliveryGifWidget(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryGifWidget extends StatelessWidget {
  const _DeliveryGifWidget();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 62,
      child: Image.asset(
        'assets/gif/delivery.gif',
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            'assets/images/delivery.gif',
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(
                Icons.directions_bike_rounded,
                color: Colors.white,
                size: 42,
              );
            },
          );
        },
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _MapSection extends StatelessWidget {
  final OrderModel order;
  final OrderTrackingState state;

  const _MapSection({required this.order, required this.state});

  void _showExpandedMapBottomSheet(BuildContext context) {
    Haptics.light();
    showAppBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      builder: (modalContext) {
        final isDark = Theme.of(modalContext).brightness == Brightness.dark;
        final screenHeight = MediaQuery.of(modalContext).size.height;
        final targetHeight = screenHeight * 0.70;

        return Container(
          height: targetHeight,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: Consumer(
              builder: (context, ref, child) {
                final liveState = ref.watch(orderTrackingProvider);
                final liveOrder = liveState.order ?? order;

                // No hardcoded coordinate fallbacks.
                final resLat =
                    liveState.restaurantLat ?? liveOrder.restaurantLat;
                final resLng =
                    liveState.restaurantLng ?? liveOrder.restaurantLng;
                final custLat = liveState.customerLat ?? liveOrder.dropLat;
                final custLng = liveState.customerLng ?? liveOrder.dropLng;
                // Only ever a genuine fix — hasRiderFix distinguishes a real
                // ping from the RTDB node's accept-time restaurant coordinates.
                final rLat = liveState.hasRiderFix ? liveState.riderLat : null;
                final rLng = liveState.hasRiderFix ? liveState.riderLng : null;

                return Column(
                  children: [
                    // Top Drag Handle & Title Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : Colors.white,
                        border: Border(
                          bottom: BorderSide(
                            color: isDark
                                ? AppColors.borderDark
                                : const Color(0xFFE2E4E8),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Drag Handle Pill
                          Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white30 : Colors.black26,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.delivery_dining_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      liveOrder.statusLabel.isNotEmpty
                                          ? liveOrder.statusLabel
                                          : context
                                                .l10n
                                                .trackingTrackingDeliveryPartner,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.textPrimaryLight,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      liveOrder.etaLabel ??
                                          context
                                              .l10n
                                              .trackingLiveTrackingActive,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(modalContext),
                                icon: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2C2C2C)
                                        : const Color(0xFFF0F0F0),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 70% Height Interactive Map View
                    Expanded(
                      child: Stack(
                        children: [
                          LiveTrackingMap(
                            riderLat: rLat,
                            riderLng: rLng,
                            heading: liveState.heading,
                            restaurantLat: resLat,
                            restaurantLng: resLng,
                            customerLat: custLat,
                            customerLng: custLng,
                            routePoints: liveState.routePoints,
                            // Lift the map buttons above the rider card.
                            controlsBottom: liveOrder.hasRider ? 104 : 24,
                          ),

                          // Floating Rider Partner Card Overlay
                          if (liveOrder.hasRider)
                            Positioned(
                              bottom: 16,
                              left: 16,
                              right: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.cardDark
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Image.asset(
                                      'assets/images/bike.png',
                                      width: 32,
                                      height: 32,
                                      errorBuilder:
                                          (context, error, stackTrace) => Icon(
                                            Icons.two_wheeler_rounded,
                                            color: AppColors.primary,
                                            size: 28,
                                          ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (liveOrder.deliveryPartner?.name ??
                                                        '')
                                                    .isNotEmpty
                                                ? liveOrder
                                                      .deliveryPartner!
                                                      .name
                                                : context
                                                      .l10n
                                                      .trackingDeliveryPartnerTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? Colors.white
                                                  : AppColors.textPrimaryLight,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            context
                                                .l10n
                                                .trackingOnTheWayToAddress,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // See the expanded map above: no invented coordinates.
    final resLat = state.restaurantLat ?? order.restaurantLat;
    final resLng = state.restaurantLng ?? order.restaurantLng;
    final custLat = state.customerLat ?? order.dropLat;
    final custLng = state.customerLng ?? order.dropLng;
    final rLat = state.hasRiderFix ? state.riderLat : null;
    final rLng = state.hasRiderFix ? state.riderLng : null;

    return GestureDetector(
      onTap: () => _showExpandedMapBottomSheet(context),
      child: Container(
        height: 220,
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: Stack(
          children: [
            Positioned.fill(
              child: LiveTrackingMap(
                riderLat: rLat,
                riderLng: rLng,
                heading: state.heading,
                restaurantLat: resLat,
                restaurantLng: resLng,
                customerLat: custLat,
                customerLng: custLng,
                routePoints: state.routePoints,
              ),
            ),

            // Now that the bike marker hides without a real fix, say so.
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: !(order.hasRider && !state.hasRiderFix)
                          ? const SizedBox.shrink()
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white24,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 10,
                                    height: 10,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.6,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      context.l10n.trackingLocatingRider,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _expandMapChip(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tap hint button overlay.
  Widget _expandMapChip(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.trackingExpandMap,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.open_in_full_rounded, color: Colors.white, size: 12),
        ],
      ),
    );
  }
}

// cards

/// Shared card shell so every section matches the app's card styling.
class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );
  }
}

class _DropOtpCard extends StatelessWidget {
  final String otp;
  const _DropOtpCard({required this.otp});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.trackingDeliveryOtp,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  context.l10n.trackingShareOtpWithPartner,
                  style: TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              otp,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Promotional banners.
class _PromoBannerCarousel extends ConsumerStatefulWidget {
  const _PromoBannerCarousel();

  @override
  ConsumerState<_PromoBannerCarousel> createState() =>
      _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends ConsumerState<_PromoBannerCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;
  int _count = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _ensureAutoScroll(int count) {
    _count = count;
    if (count > 1 && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!_controller.hasClients || _count <= 1) return;
        _page = (_page + 1) % _count;
        _controller.animateToPage(
          _page,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      });
    } else if (count <= 1) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final banners = ref.watch(heroBannersProvider).value ?? const <String>[];
    if (banners.isEmpty) return const SizedBox.shrink();
    _ensureAutoScroll(banners.length);

    return Column(
      children: [
        SizedBox(
          height: 120,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i),
            itemCount: banners.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SmartImage(
                  url: banners[i],
                  category: ImageCategory.food,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
          ),
        ),
        if (banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                banners.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.primary
                        : Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Live coupons/offers below the map.
class _CouponCards extends ConsumerWidget {
  const _CouponCards();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coupons = ref.watch(couponsProvider).value ?? const [];
    if (coupons.isEmpty) return const SizedBox.shrink();

    final textScaler = MediaQuery.textScalerOf(context);
    final listHeight = (46 + textScaler.scale(34)).clamp(92.0, 140.0);

    return SizedBox(
      height: listHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 14),
        itemCount: coupons.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final c = coupons[i];
          return Container(
            width: ((MediaQuery.sizeOf(context).width - 32) * 0.85).clamp(
              0.0,
              260.0,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.cardDark
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.local_offer_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        c.discountText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      if (c.code.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.trackingCouponCode(c.code),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Section heading used on the tracking cards ("Delivery Partner",
/// "Restaurant"), with a small tinted icon like other food apps.
class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color textColor;

  const _CardTitle({
    required this.icon,
    required this.title,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Who is cooking the order and how to reach them: name, photo, address and a
/// Call button, as on other food apps' tracking screens.
class _RestaurantCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onCall;
  final VoidCallback? onChat;
  final int chatUnread;

  const _RestaurantCard({
    required this.order,
    this.onCall,
    this.onChat,
    this.chatUnread = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            icon: Icons.storefront_rounded,
            title: context.l10n.orderRestaurantLabel,
            textColor: textColor,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: order.restaurantImage.isEmpty
                    ? Container(
                        width: 52,
                        height: 52,
                        color: AppColors.primary.withValues(alpha: 0.12),
                        child: Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      )
                    : SmartImage(
                        url: order.restaurantImage,
                        category: ImageCategory.food,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: textColor,
                      ),
                    ),
                    if (order.restaurantAddress.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        order.restaurantAddress,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: secondary),
                      ),
                    ],
                    if (order.restaurantPhone.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        order.restaurantPhone,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Same order and style as the delivery-partner card: Call, then
              // Chat.
              if (onCall != null) ...[
                const SizedBox(width: 8),
                _CallIconButton(
                  onTap: onCall!,
                  tooltip: context.l10n.trackingCallRestaurant,
                ),
              ],
              if (onChat != null) ...[
                const SizedBox(width: 8),
                _ChatIconButton(
                  onTap: onChat!,
                  unread: chatUnread,
                  tooltip: order.restaurantName.trim().isEmpty
                      ? context.l10n.chatWithRestaurant
                      : context.l10n.chatWithName(order.restaurantName.trim()),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Round call button — same light-red circle on the restaurant and the
/// delivery-partner cards.
class _CallIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final String tooltip;

  const _CallIconButton({required this.onTap, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(Icons.call_rounded, color: AppColors.primary, size: 20),
          ),
        ),
      ),
    );
  }
}

/// Round chat button with an unread badge — used on the restaurant and the
/// delivery-partner cards (each opens its own conversation).
class _ChatIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final int unread;
  final String tooltip;

  const _ChatIconButton({
    required this.onTap,
    required this.unread,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = unread > 0
        ? '$tooltip, ${context.l10n.chatUnreadBadge(unread)}'
        : tooltip;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
            ),
            if (unread > 0)
              Positioned(
                top: -3,
                right: -3,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: isDark ? AppColors.cardDark : Colors.white,
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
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
}

class _DeliveryPartnerCard extends StatelessWidget {
  final DeliveryPartner partner;
  final String statusLabel;
  final VoidCallback onCall;
  final VoidCallback? onChat;
  final int chatUnread;

  const _DeliveryPartnerCard({
    required this.partner,
    required this.statusLabel,
    required this.onCall,
    this.onChat,
    this.chatUnread = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            icon: Icons.delivery_dining_rounded,
            title: context.l10n.trackingDeliveryPartnerTitle,
            textColor: textColor,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: partner.photoUrl.isEmpty
                    ? Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                        size: 28,
                      )
                    : ClipOval(
                        child: SmartImage(
                          url: partner.photoUrl,
                          category: ImageCategory.food,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name.isEmpty
                          ? context.l10n.trackingDeliveryPartnerFallback
                          : partner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (partner.rating > 0) ...[
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFF1FA855),
                            size: 15,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            partner.rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (partner.totalRatings > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            context.l10n.trackingRatingsCount(
                              partner.totalRatings,
                            ),
                            style: TextStyle(fontSize: 12.5, color: secondary),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (partner.hasPhone) ...[
                const SizedBox(width: 8),
                _CallIconButton(
                  onTap: onCall,
                  tooltip: context.l10n.trackingCallDeliveryPartner,
                ),
              ],
              // The customer ↔ delivery-partner conversation (separate from the
              // restaurant's).
              if (onChat != null) ...[
                const SizedBox(width: 8),
                _ChatIconButton(
                  onTap: onChat!,
                  unread: chatUnread,
                  tooltip: partner.name.trim().isEmpty
                      ? context.l10n.orderChatWithDeliveryPartner
                      : context.l10n.chatWithName(partner.name.trim()),
                ),
              ],
            ],
          ),
          if (partner.hasVehicleInfo) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.two_wheeler_rounded, size: 18, color: secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      partner.vehicleType,
                      partner.vehicleNumber,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  final VoidCallback onCancel;
  const _CancelButton({required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFFF6464)),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onCancel,
        icon: const Icon(
          Icons.close_rounded,
          color: Color(0xFFFF6464),
          size: 18,
        ),
        label: Text(
          context.l10n.trackingCancelOrder,
          style: const TextStyle(
            color: Color(0xFFFF6464),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _SafetyCard extends StatelessWidget {
  const _SafetyCard();

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    return _Card(
      child: Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.trackingSafetyNote,
              style: TextStyle(fontSize: 13, color: secondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryDetailsCard extends StatelessWidget {
  final OrderModel order;
  const _DeliveryDetailsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    final rows = <Widget>[
      if (order.customerName.isNotEmpty)
        _detailRow(
          Icons.person_outline_rounded,
          context.l10n.deliveryAddress,
          order.customerName,
          textColor,
          secondary,
        ),
      if (order.customerPhone.isNotEmpty)
        _detailRow(
          Icons.phone_outlined,
          context.l10n.trackingContact,
          order.customerPhone,
          textColor,
          secondary,
        ),
      if (order.deliveryAddress.isNotEmpty)
        _detailRow(
          Icons.location_on_outlined,
          context.l10n.trackingAddress,
          order.deliveryAddress,
          textColor,
          secondary,
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.trackingDeliveryDetails,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          ...rows,
        ],
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
    Color textColor,
    Color secondary,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11.5, color: secondary)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  final OrderModel order;
  const _OrderSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.trackingOrderSummary,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              if (order.orderNumber.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '#${order.orderNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(
                    '${item.quantity}×',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.variants.isEmpty
                          ? item.name
                          : '${item.name} (${item.variants.join(', ')})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.5, color: textColor),
                    ),
                  ),
                  Text(
                    '₹${item.lineTotal.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 13.5, color: secondary),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  context.l10n.trackingTotalPaid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₹${order.total.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (order.paymentMethod.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              context.l10n.trackingPaidVia(
                _paymentLabel(context, order.paymentMethod),
              ),
              style: TextStyle(fontSize: 12, color: secondary),
            ),
          ],
        ],
      ),
    );
  }

  String _paymentLabel(BuildContext context, String method) {
    switch (method) {
      case 'cash':
        return context.l10n.orderPayCashOnDelivery;
      case 'razorpay':
        return context.l10n.orderPayUpiCard;
      case 'razorpay_qr':
        return context.l10n.orderPayOnDeliveryQr;
      case 'wallet':
        return context.l10n.fudronWallet;
      default:
        return method;
    }
  }
}

/// Dynamic timeline rendered from the order's lifecycle — no hardcoded stages.
class _StatusTimelineCard extends StatelessWidget {
  final OrderModel order;
  const _StatusTimelineCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    if (order.isCancelled) {
      return _Card(
        child: Row(
          children: [
            const Icon(
              Icons.cancel_rounded,
              color: Color(0xFFFF6464),
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.statusLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  if (order.cancellationReason.isNotEmpty)
                    Text(
                      order.cancellationReason,
                      style: TextStyle(fontSize: 12.5, color: secondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final stages = order.timeline;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.trackingOrderStatus,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < stages.length; i++)
            _StageRow(
              stage: stages[i],
              isLast: i == stages.length - 1,
              textColor: textColor,
              secondary: secondary,
            ),
        ],
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  final OrderStage stage;
  final bool isLast;
  final Color textColor;
  final Color secondary;

  const _StageRow({
    required this.stage,
    required this.isLast,
    required this.textColor,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final reached = stage.isReached;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              stage.isCompleted
                  ? Icons.check_circle_rounded
                  : stage.isCurrent
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: reached ? AppColors.primary : Colors.grey.shade400,
              size: 20,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                color: stage.isCompleted
                    ? AppColors.primary
                    : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    stage.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: stage.isCurrent
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: reached ? textColor : secondary,
                    ),
                  ),
                ),
                if (stage.at != null)
                  Text(
                    _time(stage.at!),
                    style: TextStyle(fontSize: 11.5, color: secondary),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Built per call so it follows the active locale (Intl.defaultLocale).
  String _time(DateTime dt) => DateFormat('h:mm a').format(dt.toLocal());
}

class _ErrorState extends StatelessWidget {
  final String? message;
  final Future<void> Function() onRetry;
  final VoidCallback onBack;

  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: onBack,
            ),
          ),
          // Scrollable + centred: a long error message or large system text
          // can't push the Retry button off-screen.
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message ?? context.l10n.trackingCouldNotLoadOrder,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      onPressed: onRetry,
                      child: Text(
                        context.l10n.retry,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
