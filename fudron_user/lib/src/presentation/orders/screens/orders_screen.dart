import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/haptics.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_refresh_indicator.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../common_widgets/expandable_text.dart';
import '../../common_widgets/smart_image.dart';
import '../../navigation/route_names.dart';
import '../utils/reorder.dart';
import '../viewmodels/orders_viewmodel.dart';
import '../widgets/rate_order_sheet.dart';
import '../../../core/utils/localizations.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  String _selectedFilter = 'All'; // 'All', 'Delivered', 'Cancelled'
  String? _reorderingOrderId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 1);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ordersViewModelProvider.notifier).refresh();
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(ordersViewModelProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showFilterModal() {
    Haptics.light();
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final filters = ['All', 'Delivered', 'Cancelled'];

        return Container(
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.ordersListFilterTitle,
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12.h),
              ...filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return ListTile(
                  title: Text(
                    switch (filter) {
                      'Delivered' => context.l10n.filterDelivered,
                      'Cancelled' => context.l10n.filterCancelled,
                      _ => context.l10n.filterAll,
                    },
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected ? AppColors.primary : null,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () {
                    Haptics.light();
                    setState(() => _selectedFilter = filter);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : const Color(0xFF1E1E1E);
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF6B7280);
    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : const Color(0xFFF4F6F8);

    final ordersState = ref.watch(ordersViewModelProvider);

    List<OrderModel> activeList = ordersState.active;
    List<OrderModel> pastList = ordersState.past;

    // Apply Filter
    if (_selectedFilter == 'Delivered') {
      pastList = pastList
          .where((o) => o.isDelivered || o.orderStatus == 'delivered')
          .toList();
    } else if (_selectedFilter == 'Cancelled') {
      pastList = pastList
          .where((o) => o.isCancelled || o.orderStatus.contains('cancelled'))
          .toList();
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Column(
        children: [
          // 1.
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryDeep, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // App Bar Row
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 14.h),
                    child: Row(
                      children: [
                        _CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () {
                            Haptics.light();
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RouteNames.home);
                            }
                          },
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                context.l10n.myOrders,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                context.l10n.ordersSubtitle,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.normal,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        _CircleIconButton(
                          icon: Icons.tune_rounded,
                          onTap: _showFilterModal,
                        ),
                      ],
                    ),
                  ),

                  // White rounded container holding the TabBar
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24.r),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: isDark
                          ? AppColors.textSecondaryDark
                          : const Color(0xFF6B7280),
                      indicatorColor: AppColors.primary,
                      indicatorWeight: 3.h,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelStyle: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      unselectedLabelStyle: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.normal,
                      ),
                      tabs: [
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shopping_bag_outlined, size: 16.sp),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  context.l10n.activeOrdersCount(
                                    activeList.length,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shopping_bag_outlined, size: 16.sp),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  context.l10n.pastOrdersCount(pastList.length),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2.
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOrdersTabList(
                  context: context,
                  orders: activeList,
                  isActiveTab: true,
                  isDark: isDark,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                ),
                _buildOrdersTabList(
                  context: context,
                  orders: pastList,
                  isActiveTab: false,
                  isDark: isDark,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersTabList({
    required BuildContext context,
    required List<OrderModel> orders,
    required bool isActiveTab,
    required bool isDark,
    required Color textColor,
    required Color secondaryColor,
  }) {
    if (orders.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(20.r),
                decoration: BoxDecoration(
                  color: AppColors.primaryTintStrong,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  size: 40.sp,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                isActiveTab
                    ? context.l10n.ordersListNoActive
                    : context.l10n.ordersListNoPast,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                isActiveTab
                    ? context.l10n.ordersListNoActiveSubtitle
                    : context.l10n.ordersListNoPastSubtitle,
                style: TextStyle(fontSize: 12.sp, color: secondaryColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return AppRefreshIndicator(
      onRefresh: () =>
          ref.read(ordersViewModelProvider.notifier).refresh(isRefresh: true),
      child: ListView.builder(
        controller: _scrollController,
        // Bottom inset keeps the last card clear of the system nav bar.
        padding: EdgeInsets.fromLTRB(
          16.w,
          14.h,
          16.w,
          20.h + MediaQuery.viewPaddingOf(context).bottom,
        ),
        itemCount: orders.length + 1, // Orders + Need Help Card at bottom
        itemBuilder: (context, index) {
          if (index == orders.length) {
            return _buildNeedHelpCard(
              context,
              isDark,
              textColor,
              secondaryColor,
            );
          }

          final order = orders[index];
          return _buildOrderCard(
            context,
            order,
            isDark,
            textColor,
            secondaryColor,
          );
        },
      ),
    );
  }

  /// Single Order Card matching screenshot 100%
  Widget _buildOrderCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    final createdDate = order.createdAt?.toLocal();
    final dateStr = createdDate != null
        ? DateFormat('dd MMM yyyy').format(createdDate)
        : '--';
    final timeStr = createdDate != null
        ? DateFormat('hh:mm a').format(createdDate)
        : '--';
    final fullOrderedStr = createdDate != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(createdDate)
        : '--';

    final totalItems = order.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final isCancelled =
        order.isCancelled || order.orderStatus.contains('cancelled');
    final isDelivered = order.isDelivered || order.orderStatus == 'delivered';

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20.r),
          onTap: () {
            Haptics.light();
            context.push('/orders/details/${order.id}');
          },
          child: Padding(
            padding: EdgeInsets.all(16.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TOP HEADER ROW (Logo, Name, Order ID, Date/Time, Status
                // Badge)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Restaurant Circle Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Container(
                        width: 46.r,
                        height: 46.r,
                        decoration: const BoxDecoration(
                          color: Color(0xFF111111),
                          shape: BoxShape.circle,
                        ),
                        child: SmartImage(
                          url: order.restaurantImage,
                          category: ImageCategory.restaurant,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.restaurantName.isNotEmpty
                                ? order.restaurantName
                                : context.l10n.orderRestaurantLabel,
                            style: TextStyle(
                              fontSize: 16.5.sp,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (order.restaurantAddress.isNotEmpty) ...[
                            SizedBox(height: 1.h),
                            Text(
                              order.restaurantAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                color: secondaryColor,
                              ),
                            ),
                          ],
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.orderIdLabel(
                              '#${order.orderNumber.isNotEmpty ? order.orderNumber : order.id}',
                            ),
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: secondaryColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4.h),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 12.sp,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  dateStr,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 5.w,
                                  ),
                                  child: Text(
                                    '|',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: secondaryColor.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.access_time_outlined,
                                  size: 12.sp,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  timeStr,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 6.w),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 120.w),
                      child: _buildStatusBadge(order),
                    ),
                  ],
                ),

                if (isCancelled &&
                    order.cancellationReason.trim().isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEED),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 14.sp,
                          color: const Color(0xFFDC2626),
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            order.cancellationReason.trim(),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.sp,
                              height: 1.3,
                              color: const Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                SizedBox(height: 14.h),

                // ITEMS & TOTAL PRICE ROW
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(5.r),
                      ),
                      child: Text(
                        '${totalItems}x',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        context.l10n.itemCountPlural(totalItems),
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Flexible(
                      child: Text(
                        '₹${order.total.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 12.h),

                // COOKING REQUEST (when the customer left one)
                if (order.note.trim().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.edit_note_rounded,
                              size: 15.sp,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4.w),
                            Flexible(
                              child: Text(
                                context.l10n.cookingRequest,
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        ExpandableText(
                          order.note.trim(),
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: secondaryColor,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],

                // RATE CTA (if delivered & not rated)
                if (isDelivered && !order.hasRated) ...[
                  _buildRateCta(
                    context,
                    order,
                    isDark,
                    textColor,
                    secondaryColor,
                  ),
                  SizedBox(height: 12.h),
                ],

                // REORDER BUTTON
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 44.h,
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _reorderingOrderId == order.id
                        ? null
                        : () async {
                            Haptics.medium();
                            if (order.isActive) {
                              context.push('/orders/track/${order.id}');
                              return;
                            }
                            setState(() => _reorderingOrderId = order.id);
                            final buyAgainItems = await resolveReorderItems(
                              ref,
                              order,
                            );
                            if (!mounted) return;
                            setState(() => _reorderingOrderId = null);
                            if (!context.mounted) return;
                            context.push(
                              RouteNames.buyAgain,
                              extra: buyAgainItems,
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCancelled
                          ? (isDark
                                ? const Color(0xFF2C1E1E)
                                : const Color(0xFFFFF0F0))
                          : AppColors.primary,
                      foregroundColor: isCancelled
                          ? const Color(0xFFDC2626)
                          : Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        side: isCancelled
                            ? const BorderSide(
                                color: Color(0xFFFECACA),
                                width: 1,
                              )
                            : BorderSide.none,
                      ),
                    ),
                    icon: _reorderingOrderId == order.id
                        ? SizedBox(
                            width: 16.sp,
                            height: 16.sp,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isCancelled
                                  ? const Color(0xFFDC2626)
                                  : Colors.white,
                            ),
                          )
                        : Icon(
                            order.isActive
                                ? Icons.navigation_rounded
                                : Icons.refresh_rounded,
                            size: 18.sp,
                            color: isCancelled
                                ? const Color(0xFFDC2626)
                                : Colors.white,
                          ),
                    label: Text(
                      order.isActive
                          ? context.l10n.trackOrderUpper
                          : context.l10n.reorder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.bold,
                        color: isCancelled
                            ? const Color(0xFFDC2626)
                            : Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                // FOOTER ROW
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        context.l10n.orderedAtLabel(fullOrderedStr),
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: secondaryColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '|  ',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: secondaryColor.withValues(alpha: 0.4),
                            ),
                          ),
                          Flexible(
                            child: Text.rich(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              TextSpan(
                                text: context.l10n.billTotalLabel,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: secondaryColor,
                                ),
                                children: [
                                  TextSpan(
                                    text: '₹${order.total.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.bold,
                                      color: isCancelled
                                          ? const Color(0xFFDC2626)
                                          : AppColors.primary,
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(OrderModel order) {
    if (order.isDelivered || order.orderStatus == 'delivered') {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: const Color(0xFF16A34A),
              size: 14.sp,
            ),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                context.l10n.statusDelivered,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF15803D),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    } else if (order.isCancelled || order.orderStatus.contains('cancelled')) {
      final label = order.cancelledBy.toLowerCase() == 'restaurant'
          ? context.l10n.cancelledByRestaurant
          : context.l10n.cancelledByYou;
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEED),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cancel_rounded,
              color: const Color(0xFFDC2626),
              size: 14.sp,
            ),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFDC2626),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    } else {
      // Placed / awaiting restaurant or payment → amber; in-progress stages
      // keep the brand colour.
      final isPending =
          order.isAwaitingPayment ||
          const {
            'created',
            'placed',
            'pending_payment',
          }.contains(order.orderStatus);
      final fg = isPending ? AppColors.pending : AppColors.primary;
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isPending
              ? AppColors.pendingSoft
              : AppColors.primaryTintStrong,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.directions_bike_rounded, color: fg, size: 14.sp),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                order.statusLabel.isNotEmpty
                    ? order.statusLabel
                    : context.l10n.onTheWay,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.bold,
                  color: fg,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }
  }

  /// Prompts the user to rate a delivered order that hasn't been rated yet.
  Widget _buildRateCta(
    BuildContext context,
    OrderModel order,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: () => _openRatingSheet(context, order),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: const Color(0xFFBBF7D0), width: 1),
        ),
        child: Row(
          children: [
            Icon(
              Icons.star_rounded,
              color: const Color(0xFF16A34A),
              size: 18.sp,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                context.l10n.ordersListRateCta,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF15803D),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18.sp,
              color: const Color(0xFF15803D),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRatingSheet(BuildContext context, OrderModel order) async {
    Haptics.light();
    final result = await showAppBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RateOrderSheet(order: order),
    );
    if (result == true && context.mounted) {
      AppSnackbar.success(context, context.l10n.ordersListThanksForRating);
      context.go(RouteNames.home);
    }
  }

  /// Need Help?
  Widget _buildNeedHelpCard(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Container(
      margin: EdgeInsets.only(top: 6.h, bottom: 20.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.primaryTintDark : AppColors.primaryTint,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark
              ? AppColors.primaryTintDarkStrong
              : AppColors.primaryTintStrong,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(7.r),
            decoration: BoxDecoration(
              color: AppColors.primaryTintStrong,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_rounded,
              color: AppColors.primary,
              size: 18.sp,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.termsNeedHelp,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  context.l10n.ordersListNeedHelpSubtitle,
                  style: TextStyle(fontSize: 10.5.sp, color: secondaryColor),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: InkWell(
              onTap: () {
                Haptics.light();
                context.push(RouteNames.helpSupport);
              },
              borderRadius: BorderRadius.circular(20.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: AppColors.primaryTintStrong,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.headset_mic_rounded,
                      color: AppColors.primary,
                      size: 14.sp,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        context.l10n.ordersListContactSupport,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        width: 38.r,
        height: 38.r,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF1E1E1E), size: 20.sp),
      ),
    );
  }
}
