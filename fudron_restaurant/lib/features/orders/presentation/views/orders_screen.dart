import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/widgets/brand_icon_badge.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/controllers/order_chat_controller.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_reason_dialog.dart';
import 'package:food_user_application/features/orders/presentation/widgets/live_order_card.dart'; // NEW
import 'package:food_user_application/features/orders/presentation/widgets/resend_rider_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_type_badges.dart';
import 'package:food_user_application/features/orders/presentation/widgets/takeaway_handover_button.dart';
import 'package:food_user_application/features/business_settings/data/business_settings_repository.dart';
import 'package:food_user_application/features/orders/presentation/widgets/cancel_accepted_order_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_chat_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_alert_permissions_banner.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/widgets/fssai_banner.dart';
import 'package:food_user_application/core/widgets/app_refresh_indicator.dart';
import 'package:food_user_application/core/utils/phone_launcher.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/utils/status_colors.dart';

class _TabConfig {
  final String label;
  final IconData icon;
  const _TabConfig(this.label, this.icon);
}

const _tabs = [
  _TabConfig('New Orders', Icons.receipt_long_outlined),
  _TabConfig('All', Icons.layers_outlined),
  _TabConfig('Preparing', Icons.soup_kitchen_outlined),
  _TabConfig('Ready', Icons.shopping_bag_outlined),
  _TabConfig('Out for delivery', Icons.delivery_dining_outlined),
  _TabConfig('Completed', Icons.check_circle_outline),
  _TabConfig('Cancelled', Icons.cancel_outlined),
];

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            // Shown only while a setting blocks the new-order ring / popup.
            const OrderAlertPermissionsBanner(),
            _buildTabBar(context),
            // Only the lists rebuild when the orders change (every socket event
            // refreshes them); the app bar and tab bar stay put.
            Expanded(
              child: Consumer(
                builder: (context, ref, _) => ref
                    .watch(liveOrdersControllerProvider)
                    .when(
                      // A failed background refresh (socket reconnect, app
                      // resume) keeps the last list instead of replacing it
                      // with an error.
                      skipError: true,
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                apiErrorMessage(
                                  error,
                                  'Failed to load orders.',
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () => ref
                                    .read(liveOrdersControllerProvider.notifier)
                                    .refresh(),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      data: (orders) => _buildTabViews(context, ref, orders),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabViews(
    BuildContext context,
    WidgetRef ref,
    List<OrderModel> orders,
  ) {
    final isOffline = ref.watch(isAcceptingOrdersProvider) == false;

    final newOrders =
        orders
            .where(
              (o) =>
                  !o.isAwaitingRelease &&
                  [
                    'new',
                    'preparing',
                    'ready',
                    'out_for_delivery',
                  ].contains(o.restaurantBucket),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final upcomingScheduled = orders.where((o) => o.isAwaitingRelease).toList()
      ..sort(
        (a, b) => (a.scheduledAt ?? a.createdAt).compareTo(
          b.scheduledAt ?? b.createdAt,
        ),
      );
    final all = [...orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final preparing = orders
        .where((o) => o.restaurantBucket == 'preparing')
        .toList();
    final ready = orders.where((o) => o.restaurantBucket == 'ready').toList();
    final outForDelivery = orders
        .where((o) => o.restaurantBucket == 'out_for_delivery')
        .toList();
    final completed = orders
        .where((o) => o.restaurantBucket == 'completed')
        .toList();
    final cancelled = orders
        .where((o) => o.restaurantBucket == 'cancelled')
        .toList();

    return TabBarView(
      children: [
        _buildLiveOrderList(
          context,
          newOrders,
          scheduled: upcomingScheduled,
          emptyIcon: isOffline
              ? Icons.storefront_outlined
              : Icons.notifications_active_outlined,
          emptyText: isOffline
              ? 'Make Online for New order'
              : 'You are Online waiting for Order',
        ),
        _buildOrderList(context, all, emptyText: 'No orders yet'),
        _buildOrderList(
          context,
          preparing,
          emptyText: 'No orders being prepared',
        ),
        _buildOrderList(
          context,
          ready,
          emptyText: 'No orders ready for pickup',
        ),
        _buildOrderList(
          context,
          outForDelivery,
          emptyText: 'No orders out for delivery',
        ),
        _buildOrderList(
          context,
          completed,
          emptyText: 'No completed orders yet',
        ),
        _buildOrderList(context, cancelled, emptyText: 'No cancelled orders'),
      ],
    );
  }

  Widget _buildLiveOrderList(
    BuildContext context,
    List<OrderModel> orders, {
    required String emptyText,
    IconData? emptyIcon,
    List<OrderModel> scheduled = const [],
  }) {
    return AppRefreshIndicator(
      onRefresh: () {
        ref.invalidate(restaurantBusinessSettingsProvider);
        return ref.read(liveOrdersControllerProvider.notifier).refresh();
      },
      child: orders.isEmpty && scheduled.isEmpty
          ? ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 100,
                    horizontal: 10,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // While the Online/Offline switch is saving, the loader
                        // shows here in place of the big bell, not in the
                        // switch.
                        ValueListenableBuilder<bool>(
                          valueListenable: availabilitySaving,
                          builder: (context, saving, _) => Column(
                            children: [
                              if (saving)
                                const SizedBox(
                                  width: 160,
                                  height: 160,
                                  child: Center(
                                    child: SizedBox(
                                      width: 64,
                                      height: 64,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 5,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                )
                              else if (emptyIcon != null)
                                BrandIconBadge(icon: emptyIcon, size: 160),
                              if (saving || emptyIcon != null)
                                const SizedBox(height: 32),
                              if (saving)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Updating your status…',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: AppColors.primary),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          emptyText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _listPadding(context),
              // +1 for header, +1 for the scheduled group's heading when shown
              itemCount:
                  orders.length +
                  1 +
                  (scheduled.isEmpty ? 0 : scheduled.length + 1),
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              findItemIndexCallback: (key) {
                if (key is! ValueKey<String>) return null;
                final live = orders.indexWhere((o) => o.id == key.value);
                if (live >= 0) return live + 1;
                final later = scheduled.indexWhere((o) => o.id == key.value);
                return later >= 0 ? orders.length + 2 + later : null;
              },
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const _LiveOrderHeader();
                }
                if (index <= orders.length) {
                  final order = orders[index - 1];
                  return LiveOrderCard(key: ValueKey(order.id), order: order);
                }
                final scheduledIndex = index - orders.length - 2;
                if (scheduledIndex < 0) {
                  return _ScheduledGroupHeader(count: scheduled.length);
                }
                final order = scheduled[scheduledIndex];
                return _OrderCard(key: ValueKey(order.id), order: order);
              },
            ),
    );
  }

  /// Order cards keep a readable width on tablets; the list itself stays full
  /// width so the whole tab scrolls and pulls to refresh.
  EdgeInsets _listPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width > Breakpoints.contentMaxWidth + 32
        ? (width - Breakpoints.contentMaxWidth) / 2
        : 16.0;
    return EdgeInsets.fromLTRB(horizontal, 16, horizontal, 140);
  }

  Widget _buildOrderList(
    BuildContext context,
    List<OrderModel> orders, {
    required String emptyText,
    String? headerCount,
    IconData? emptyIcon,
  }) {
    return AppRefreshIndicator(
      onRefresh: () {
        ref.invalidate(restaurantBusinessSettingsProvider);
        return ref.read(liveOrdersControllerProvider.notifier).refresh();
      },
      child: orders.isEmpty
          ? ListView(
              children: [
                if (headerCount != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Text(
                      headerCount,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 100,
                    horizontal: 10,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (emptyIcon != null) ...[
                          BrandIconBadge(icon: emptyIcon, size: 160),
                          const SizedBox(height: 32),
                        ],
                        Text(
                          emptyText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _listPadding(context),
              itemCount: orders.length + 1, // +1 for banner
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              findItemIndexCallback: (key) {
                if (key is! ValueKey<String>) return null;
                final i = orders.indexWhere((o) => o.id == key.value);
                return i >= 0 ? i : null;
              },
              itemBuilder: (context, index) {
                if (index == orders.length) {
                  return const _DeliveryBanner();
                }
                final order = orders[index];
                return _OrderCard(key: ValueKey(order.id), order: order);
              },
            ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final restaurant = ref.watch(restaurantProfileControllerProvider).value;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      elevation: 0,
      titleSpacing: 16,
      toolbarHeight: 70,
      title: GestureDetector(
        onTap: () => context.push('/restaurant-status'),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFF5B3B68),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.hardEdge,
                child: restaurant?.profileImage.isNotEmpty == true
                    ? CachedNetworkImage(
                        imageUrl: restaurant!.profileImage,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) =>
                            const Icon(Icons.storefront, color: Colors.white70),
                      )
                    : const Icon(Icons.storefront, color: Colors.white70),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      // "Hello, … 👋" left room for only a letter or two of the
                      // name next to the Online toggle.
                      restaurant?.restaurantName ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            restaurant?.fullAddress.isNotEmpty == true
                                ? restaurant!.fullAddress
                                : 'Address not set',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        const _AvailabilityToggle(),
        const SizedBox(width: 8),
        Builder(
          builder: (context) {
            final unreadCount =
                ref.watch(notificationsControllerProvider).value?.unreadCount ??
                0;
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.notifications_none,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                  onPressed: () => context.push('/notifications'),
                ),
                // The badge sat on top of the bell and swallowed taps, so the
                // bell only opened from its very edge.
                if (unreadCount > 0)
                  Positioned(
                    right: 4,
                    top: 6,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          unreadCount > 9 ? '9+' : '$unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).appBarTheme.backgroundColor,
      child: TabBar(
        isScrollable: true,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: isDarkMode ? AppColors.surfaceDark : Colors.white,
          border: Border.all(color: AppColors.primary),
          borderRadius: BorderRadius.circular(30),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.primary,
        unselectedLabelColor: Colors.grey.shade600,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        tabAlignment: TabAlignment.start,
        padding: EdgeInsets.zero,
        labelPadding: const EdgeInsets.symmetric(horizontal: 12),
        tabs: _tabs
            .map(
              (tab) => Tab(
                height: 40,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(tab.icon, size: 18),
                    const SizedBox(width: 6),
                    Text(tab.label),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _AvailabilityToggle extends ConsumerStatefulWidget {
  const _AvailabilityToggle();

  @override
  ConsumerState<_AvailabilityToggle> createState() =>
      _AvailabilityToggleState();
}

final ValueNotifier<bool> availabilitySaving = ValueNotifier(false);

class _AvailabilityToggleState extends ConsumerState<_AvailabilityToggle> {
  bool _isSaving = false;

  Future<void> _toggle(bool value) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    availabilitySaving.value = true;
    try {
      await ref
          .read(restaurantProfileControllerProvider.notifier)
          .updateAvailability(value);
    } catch (e) {
      if (mounted) {
        final message = apiErrorMessage(
          e,
          'Failed to update status. Please try again.',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      availabilitySaving.value = false;
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(isAcceptingOrdersProvider) ?? false;
    final blocked = fssaiBlocksGoingOnline(ref) && !isOnline;

    return Container(
      padding: const EdgeInsets.only(left: 10, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: isOnline
            ? AppColors.success.withValues(alpha: 0.15)
            : Colors.grey.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOnline ? AppColors.success : Colors.grey.shade400,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              color: isOnline ? AppColors.success : Colors.grey.shade600,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          // No spinner here: while saving the switch just locks, and the loader
          // shows on the big bell in the orders list.
          SizedBox(
            height: 32,
            child: FittedBox(
              fit: BoxFit.contain,
              // FSSAI blocked: offline and disabled; a tap says why.
              child: GestureDetector(
                onTap: blocked ? () => showFssaiBlockedSnack(context) : null,
                child: Switch(
                  value: isOnline,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.success,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: blocked || _isSaving ? null : _toggle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Order ids with a status update in flight from an [_OrderCard].
final Set<String> _inFlightOrderIds = {};

class _OrderCard extends ConsumerWidget {
  const _OrderCard({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isCancelled =
        order.orderStatus == 'cancelled' ||
        order.orderStatus == 'cancelled_by_restaurant';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDarkMode
                ? Colors.black.withValues(alpha: 0.2)
                : Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: isDarkMode ? AppColors.surfaceDark : Colors.white,
          child: InkWell(
            onTap: () => context.push('/order-details/${order.id}'),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: ID, Badge, Date
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isCancelled
                              ? Colors.grey.shade100
                              : AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.receipt_long,
                          color: isCancelled ? Colors.grey : AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                order.formattedDisplayId,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (order.restaurantBucket == 'new') ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'NEW',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat(
                          'd MMM  •  h:mm a',
                        ).format(order.createdAt.toLocal()),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  if (OrderTypeBadges.hasAny(order))
                    OrderTypeBadges(
                      order: order,
                      padding: const EdgeInsets.only(top: 12),
                    ),
                  const SizedBox(height: 16),

                  // Row 2: Customer info
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCancelled
                              ? Colors.grey.shade100
                              : AppColors.primaryTint,
                        ),
                        child: Icon(
                          Icons.person,
                          color: isCancelled ? Colors.grey : AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.customerName,
                              style: TextStyle(
                                fontSize: 15,
                                color: isDarkMode
                                    ? Colors.white
                                    : Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            if (order.customerPhone.isNotEmpty)
                              Text(
                                order.customerPhone,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDarkMode
                                      ? Colors.white54
                                      : Colors.grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Call first (red), then chat.
                      Tooltip(
                        message: 'Call customer',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => callPhone(context, order.customerPhone),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.call_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (OrderChatButton.appliesTo(order)) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: OrderChatButton(order: order, compact: true),
                        ),
                      ],
                      if (OrderChatHistoryButton.appliesTo(order)) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: OrderChatHistoryButton(
                            order: order,
                            compact: true,
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 16),
                  const _DashedDivider(),
                  const SizedBox(height: 16),

                  // Row 3: Order Amount & Illustration
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isCancelled
                          ? const Color(0xFFFFF0F0)
                          : const Color(0xFFF0F8F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.restaurantEarning != null
                                    ? "You'll receive"
                                    : 'Item total',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '₹${(order.restaurantEarning ?? order.itemTotal).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 24,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        BrandIconBadge(
                          icon: isCancelled
                              ? Icons.cancel_outlined
                              : Icons.receipt_long_rounded,
                          size: 56,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  // Actions
                  _buildActions(context, ref, order),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, WidgetRef ref, OrderModel order) {
    Future<void> updateStatus(String newStatus, {String? reason}) async {
      // Guards against a double tap sending the same transition twice.
      if (!_inFlightOrderIds.add(order.id)) return;
      try {
        await ref
            .read(liveOrdersControllerProvider.notifier)
            .updateStatus(order.id, newStatus, note: reason);
      } catch (e) {
        if (context.mounted) {
          final message = apiErrorMessage(
            e,
            'Failed to update order. Please try again.',
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message), backgroundColor: AppColors.error),
          );
        }
      } finally {
        _inFlightOrderIds.remove(order.id);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusActions(context, order, updateStatus),
        TakeawayHandoverButton(order: order),
        CancelAcceptedOrderButton(
          order: order,
          onCancel: (reason) =>
              updateStatus('cancelled_by_restaurant', reason: reason),
        ),
      ],
    );
  }

  Widget _buildStatusActions(
    BuildContext context,
    OrderModel order,
    Future<void> Function(String newStatus, {String? reason}) updateStatus,
  ) {
    switch (order.orderStatus) {
      case 'created':
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final reason = await showOrderReasonDialog(
                    context,
                    title: 'Reject this order?',
                    confirmLabel: 'Reject',
                  );
                  if (reason != null) {
                    await updateStatus(
                      'cancelled_by_restaurant',
                      reason: reason,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.close, size: 20),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Reject',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => updateStatus('confirmed'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, size: 20),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Accept',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case 'confirmed':
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => updateStatus('preparing'),
            icon: const Icon(Icons.soup_kitchen, size: 20),
            label: const Text(
              'Start Preparing',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        );
      case 'preparing':
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => updateStatus('ready_for_pickup'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text(
              'Mark Ready for Pickup',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        );
      case 'ready_for_pickup' when order.isTakeaway:
        return const Row(
          children: [
            Icon(Icons.storefront_outlined, size: 20, color: Colors.grey),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ready — waiting for the customer to collect',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ),
          ],
        );
      case 'ready_for_pickup':
        return Row(
          children: [
            Icon(
              order.dispatchStatus == 'unassigned'
                  ? Icons.hourglass_top
                  : Icons.delivery_dining,
              size: 20,
              color: Colors.grey,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                order.dispatchStatus == 'unassigned'
                    ? 'Waiting for a delivery partner'
                    : 'Delivery partner assigned',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ),
            if (order.canResendToRiders)
              ResendRiderButton(order: order, compact: true),
          ],
        );
      case 'reached_pickup':
      case 'picked_up':
      case 'reached_drop':
        return Text(switch (order.orderStatus) {
          'reached_pickup' => 'Rider at restaurant',
          'reached_drop' => 'Rider reached the customer',
          _ => 'On the way to the customer',
        }, style: const TextStyle(fontSize: 14, color: Colors.grey));
      case 'delivered':
        return Row(
          children: [
            const Icon(
              Icons.check_circle,
              size: 20,
              color: StatusColors.success,
            ),
            const SizedBox(width: 8),
            Text(
              order.isTakeaway ? 'Collected' : 'Delivered',
              style: TextStyle(
                color: StatusColors.success,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        );
      case 'cancelled':
      case 'cancelled_by_restaurant':
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0F0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.cancel_outlined,
                color: StatusColors.failed,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cancelled',
                      style: TextStyle(
                        color: StatusColors.failed,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (order.cancellationReason.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          order.cancellationReason.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      default:
        return Text(
          order.cancellationReason.isNotEmpty
              ? 'Cancelled: ${order.cancellationReason}'
              : 'Cancelled',
          style: const TextStyle(color: AppColors.error, fontSize: 14),
        );
    }
  }
}

class _CountdownText extends StatefulWidget {
  const _CountdownText({required this.deadline, required this.onExpired});

  final DateTime deadline;
  final VoidCallback onExpired;

  @override
  State<_CountdownText> createState() => _CountdownTextState();
}

class _CountdownTextState extends State<_CountdownText> {
  Timer? _timer;
  late Duration _remaining = widget.deadline.difference(DateTime.now());
  bool _hasExpired = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = widget.deadline.difference(DateTime.now());
      if (remaining.isNegative) {
        _timer?.cancel();
        if (!_hasExpired) {
          _hasExpired = true;
          widget.onExpired();
        }
      }
      if (mounted) setState(() => _remaining = remaining);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return const Text(
        'Expired',
        style: TextStyle(
          color: AppColors.error,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      );
    }
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return Text(
      '$minutes:$seconds',
      style: TextStyle(
        color: _remaining.inSeconds < 60 ? AppColors.error : AppColors.primary,
        fontWeight: FontWeight.w900,
        fontSize: 18,
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 6.0;
        const dashHeight = 1.0;
        final dashCount = (boxWidth / (2 * dashWidth)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: dashHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? Colors.grey[800]
                      : const Color(0xFFE0E0E0),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _DeliveryBanner extends StatelessWidget {
  const _DeliveryBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 32),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delivery_dining,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delivering happiness',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fast  •  Reliable  •  Always',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white54
                        : Colors.black54,
                    fontSize: 12,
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

class _ScheduledGroupHeader extends StatelessWidget {
  const _ScheduledGroupHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.event_outlined, color: AppColors.warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming scheduled orders ($count)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Paid in advance. They ring shortly before the slot; '
                  'you can also accept them now.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveOrderHeader extends ConsumerWidget {
  const _LiveOrderHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The real state of the live-update socket.
    final connected = ref.watch(
      orderChatControllerProvider.select((s) => s.connected),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.sensors, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Live Order Status',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Track all accepted orders in real-time',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.refresh, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order updates',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          connected ? 'Live' : 'Connecting…',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (connected) ...[
                          const SizedBox(width: 4),
                          const _BlinkingDot(),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BlinkingDot extends StatefulWidget {
  const _BlinkingDot();

  @override
  _BlinkingDotState createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Icon(Icons.circle, size: 6, color: Colors.green.shade600),
    );
  }
}
