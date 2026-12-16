import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/back_navigation.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/services/review_service.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_refresh_indicator.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../navigation/route_names.dart';
import '../../referral/viewmodels/referral_viewmodel.dart';
import '../viewmodels/orders_viewmodel.dart';
import '../widgets/previous_conversations_card.dart';

class OrderDeliveredScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDeliveredScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDeliveredScreen> createState() =>
      _OrderDeliveredScreenState();
}

class _OrderDeliveredScreenState extends ConsumerState<OrderDeliveredScreen> {
  // Both start empty: the user picks every star themselves.
  int _deliveryRating = 0;
  int _foodRating = 0;
  bool _isSubmittingRating = false;
  // Optional written reviews, saved as ratings.restaurant.comment /
  // ratings.deliveryPartner.comment (max 500 chars each).
  final _foodComment = TextEditingController();
  final _deliveryComment = TextEditingController();

  @override
  void dispose() {
    _foodComment.dispose();
    _deliveryComment.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ordersViewModelProvider.notifier).refresh(isRefresh: true);
    });
  }

  Future<void> _submitRating(OrderModel order) async {
    final hasPartner = order.deliveryPartner != null;
    if (_isSubmittingRating) return;
    if (_foodRating == 0 || (hasPartner && _deliveryRating == 0)) {
      AppSnackbar.error(
        context,
        hasPartner
            ? context.l10n.orderDeliveredRateBoth
            : context.l10n.orderDeliveredRateFood,
      );
      return;
    }
    // In-app review only when both the food and the delivery went well.
    final rating = hasPartner && _deliveryRating < _foodRating
        ? _deliveryRating
        : _foodRating;
    setState(() => _isSubmittingRating = true);

    Haptics.medium();
    final err = await ref
        .read(ordersViewModelProvider.notifier)
        .submitRating(
          order.id,
          restaurantRating: _foodRating,
          deliveryPartnerRating: hasPartner ? _deliveryRating : null,
          restaurantComment: _foodComment.text.trim().isEmpty
              ? null
              : _foodComment.text.trim(),
          deliveryPartnerComment:
              !hasPartner || _deliveryComment.text.trim().isEmpty
              ? null
              : _deliveryComment.text.trim(),
        );

    if (mounted) {
      setState(() => _isSubmittingRating = false);
      if (err == null) {
        AppSnackbar.success(
          context,
          context.l10n.orderDeliveredThanksForRating,
        );
        ReviewService.requestReviewIfQualified(rating);
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (mounted) context.go(RouteNames.home);
      } else {
        AppSnackbar.error(context, err);
      }
    }
  }

  Future<void> _dialPhone(String phone) async {
    if (phone.isEmpty) return;
    Haptics.light();
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));

    final scaffoldBg = isDark
        ? AppColors.backgroundDark
        : const Color(0xFFF6F8FA);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(RouteNames.home);
      },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: orderAsync.when(
          loading: () => Scaffold(
            backgroundColor: scaffoldBg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => context.backOr(),
              ),
            ),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Scaffold(
            backgroundColor: scaffoldBg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => context.backOr(),
              ),
            ),
            body: Center(
              child: Text(
                context.l10n.orderDetailsCouldNotLoad,
                style: TextStyle(
                  color: isDark ? Colors.white : AppColors.textPrimaryLight,
                ),
              ),
            ),
          ),
          data: (order) {
            // Blank when unknown: the order time is not the delivery time.
            final deliveredTime = order.deliveredAt;
            final timeStr = deliveredTime != null
                ? DateFormat('hh:mm a').format(deliveredTime.toLocal())
                : '';
            final totalItems = order.items.fold<int>(
              0,
              (sum, i) => sum + i.quantity,
            );
            final itemsCountText = context.l10n.orderDeliveredItemsCount(
              totalItems,
            );

            final partnerName = order.deliveryPartner?.name.isNotEmpty == true
                ? order.deliveryPartner!.name
                : '';

            return Column(
              children: [
                _GreenDeliveredHeader(
                  order: order,
                  timeStr: timeStr,
                  itemsCountText: itemsCountText,
                ),

                // SCROLLABLE BODY CONTENT BELOW HEADER (REFRESHES
                // INDEPENDENTLY)
                Expanded(
                  child: AppRefreshIndicator(
                    onRefresh: () async {
                      await ref
                          .read(ordersViewModelProvider.notifier)
                          .refresh(isRefresh: true);
                    },
                    child: CustomScrollView(
                      key: PageStorageKey('order_delivered_${widget.orderId}'),
                      // Clamping (not bouncing) so the page doesn't drift on
                      // iOS; AlwaysScrollable keeps pull-to-refresh alive on
                      // short content.
                      physics: const ClampingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        // FLOATING RATING CARD BELOW HEADER
                        SliverToBoxAdapter(
                          child: Transform.translate(
                            offset: Offset(0, -18.h),
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: _DeliveryRatingCard(
                                order: order,
                                partnerName: partnerName,
                                deliveryRating: _deliveryRating > 0
                                    ? _deliveryRating
                                    : order.deliveryRating.toInt(),
                                foodRating: _foodRating > 0
                                    ? _foodRating
                                    : order.foodRating.toInt(),
                                alreadyRated: order.hasRated,
                                submitting: _isSubmittingRating,
                                onRate: (rating) {
                                  Haptics.light();
                                  setState(() => _deliveryRating = rating);
                                },
                                onRateFood: (rating) {
                                  Haptics.light();
                                  setState(() => _foodRating = rating);
                                },
                                foodComment: _foodComment,
                                deliveryComment: _deliveryComment,
                                onSubmit: () => _submitRating(order),
                                onCall: () => _dialPhone(
                                  order.deliveryPartner?.phone ?? '',
                                ),
                              ),
                            ),
                          ),
                        ),

                        // BODY CONTENT SLIVERS
                        SliverPadding(
                          // Bottom inset keeps the last card clear of the nav
                          // bar.
                          padding: EdgeInsets.fromLTRB(
                            16.w,
                            0.h,
                            16.w,
                            40.h + MediaQuery.viewPaddingOf(context).bottom,
                          ),
                          sliver: SliverList.list(
                            children: [
                              // ORDER SUMMARY DOTTED HEADER
                              const _OrderSummaryDottedHeader(),

                              SizedBox(height: 16.h),

                              // ORDER SUMMARY LOCATIONS CARD
                              _OrderSummaryLocationsCard(order: order),

                              SizedBox(height: 16.h),

                              // DELIVERY SAFETY CARD
                              const _DeliverySafetyCard(),

                              SizedBox(height: 16.h),

                              // REFERRAL BANNER
                              const _ReferralBannerCard(),

                              SizedBox(height: 16.h),

                              // ALL CONVERSATION THREADS CARD
                              PreviousConversationsCard(order: order),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Green Header
class _GreenDeliveredHeader extends StatelessWidget {
  final OrderModel order;
  final String timeStr;
  final String itemsCountText;

  const _GreenDeliveredHeader({
    required this.order,
    required this.timeStr,
    required this.itemsCountText,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final titleText = order.restaurantName.isNotEmpty
        ? order.restaurantName
        : context.l10n.orderRestaurantLabel;
    final subtitleText = [
      if (timeStr.isNotEmpty) timeStr,
      if (itemsCountText.isNotEmpty) itemsCountText,
    ].join(' • ');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16.w, topPadding + 12.h, 16.w, 36.h),
      decoration: BoxDecoration(color: AppColors.primary),
      child: Row(
        children: [
          _CircleHeaderButton(
            icon: Icons.arrow_back_rounded,
            // Only ever reached from the tracking screen, which is finished by
            // now — popping to it just bounced the user around.
            onTap: () => context.go(RouteNames.home),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titleText,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitleText.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 36.w), // Keep title nicely centered
        ],
      ),
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleHeaderButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        width: 36.r,
        height: 36.r,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.22),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20.sp),
      ),
    );
  }
}

// Rating Card
class _DeliveryRatingCard extends StatelessWidget {
  final OrderModel order;
  final String partnerName;
  final int deliveryRating;
  final int foodRating;
  final bool alreadyRated;
  final bool submitting;
  final ValueChanged<int> onRate;
  final ValueChanged<int> onRateFood;
  final VoidCallback onSubmit;
  final VoidCallback onCall;
  final TextEditingController foodComment;
  final TextEditingController deliveryComment;

  const _DeliveryRatingCard({
    required this.order,
    required this.partnerName,
    required this.deliveryRating,
    required this.foodRating,
    required this.alreadyRated,
    required this.submitting,
    required this.onRate,
    required this.onRateFood,
    required this.onSubmit,
    required this.onCall,
    required this.foodComment,
    required this.deliveryComment,
  });

  /// Before rating: an optional comment box.
  Widget _comment(
    BuildContext context,
    TextEditingController controller,
    String savedComment,
    String hint,
    bool isDark,
    Color textColor,
  ) {
    if (alreadyRated) {
      final saved = savedComment.trim();
      if (saved.isEmpty) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: 10.h),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFF6F6F7),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Text(
          '"$saved"',
          style: TextStyle(fontSize: 13.5.sp, height: 1.4, color: textColor),
        ),
      );
    }
    final borderColor = isDark ? Colors.white24 : const Color(0xFFDADCE0);
    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: TextField(
        controller: controller,
        minLines: 2,
        maxLines: 4,
        maxLength: 500,
        enabled: !submitting,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(fontSize: 14.sp, color: textColor),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13.sp,
            color: isDark ? Colors.white38 : const Color(0xFF9AA0A6),
          ),
          isDense: true,
          filled: true,
          fillColor: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFFAFAFA),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: 10.h,
          ),
          counterStyle: TextStyle(
            fontSize: 10.5.sp,
            color: isDark ? Colors.white38 : const Color(0xFF9AA0A6),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _stars(int value, ValueChanged<int>? onTap, bool isDark) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: List.generate(5, (index) {
      final starIndex = index + 1;
      final isSelected = starIndex <= value;
      return InkWell(
        onTap: onTap == null ? null : () => onTap(starIndex),
        borderRadius: BorderRadius.circular(20.r),
        child: Padding(
          padding: EdgeInsets.all(4.r),
          child: Icon(
            isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
            color: isSelected
                ? const Color(0xFFFFB01D)
                : (isDark ? Colors.white30 : const Color(0xFFC4C4C4)),
            size: 34.sp,
          ),
        ),
      );
    }),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark
        ? AppColors.textPrimaryDark
        : const Color(0xFF1E1E1E);
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF6B7280);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Partner Name & Verified Checkmark Badge
          Row(
            children: [
              Text(
                partnerName.isNotEmpty
                    ? context.l10n.orderDeliveredByPrefix
                    : context.l10n.statusDelivered,
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (partnerName.isNotEmpty)
                Flexible(
                  child: Text(
                    partnerName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              SizedBox(width: 5.w),
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 17.sp,
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            context.l10n.orderDeliveredHowWasFood,
            style: TextStyle(
              color: primaryTextColor,
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12.h),
          _stars(foodRating, alreadyRated ? null : onRateFood, isDark),
          _comment(
            context,
            foodComment,
            order.foodRatingComment,
            context.l10n.rateOrderFoodCommentHint,
            isDark,
            primaryTextColor,
          ),
          if (order.deliveryPartner != null) ...[
            SizedBox(height: 18.h),
            Text(
              context.l10n.orderDeliveredHowWasDelivery,
              style: TextStyle(
                color: primaryTextColor,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h),
            _stars(deliveryRating, alreadyRated ? null : onRate, isDark),
            _comment(
              context,
              deliveryComment,
              order.deliveryRatingComment,
              context.l10n.rateOrderDeliveryCommentHint,
              isDark,
              primaryTextColor,
            ),
          ],
          if (!alreadyRated) ...[
            SizedBox(height: 18.h),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: submitting ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: submitting
                    ? SizedBox(
                        width: 20.r,
                        height: 20.r,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.l10n.orderDeliveredSubmitRating,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
              ),
            ),
          ],

          // Contact Partner Sub-Row, when there is a number to call
          if (order.deliveryPartner?.phone.isNotEmpty == true) ...[
            SizedBox(height: 20.h),
            Divider(
              color: isDark ? AppColors.borderDark : const Color(0xFFF1F5F9),
              height: 1,
            ),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.orderDeliveredNotDelivered,
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      GestureDetector(
                        onTap: onCall,
                        child: Text(
                          context.l10n.orderDeliveredContactPartner,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                InkWell(
                  onTap: onCall,
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    width: 48.r,
                    height: 48.r,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.cardDark
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Icon(
                      Icons.call_rounded,
                      color: AppColors.primary,
                      size: 22.sp,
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

// Section Header
class _OrderSummaryDottedHeader extends StatelessWidget {
  const _OrderSummaryDottedHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dotColor = isDark ? Colors.white30 : const Color(0xFFE2E8F0);

    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = (constraints.maxWidth / 6.w).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  count,
                  (_) => Container(width: 3.w, height: 1.5.h, color: dotColor),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Text(
            context.l10n.orderDeliveredOrderSummary,
            style: TextStyle(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : const Color(0xFF64748B),
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = (constraints.maxWidth / 6.w).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  count,
                  (_) => Container(width: 3.w, height: 1.5.h, color: dotColor),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// Locations Summary
class _OrderSummaryLocationsCard extends StatelessWidget {
  final OrderModel order;

  const _OrderSummaryLocationsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark
        ? AppColors.textPrimaryDark
        : const Color(0xFF1E1E1E);
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF64748B);
    final dividerColor = isDark
        ? AppColors.borderDark
        : const Color(0xFFF1F5F9);

    final restaurantName = order.restaurantName.isNotEmpty
        ? order.restaurantName
        : context.l10n.orderRestaurantLabel;
    final customerName = order.customerName.isNotEmpty
        ? order.customerName
        : context.l10n.addressTypeHome;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Restaurant Pickup Location Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primary,
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurantName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryTextColor,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (order.restaurantAddress.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        order.restaurantAddress,
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12.sp,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),
          Divider(color: dividerColor, height: 1),
          SizedBox(height: 14.h),

          // Drop-off Location Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.home_rounded,
                  color: AppColors.primary,
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.orderDeliveredTo(customerName),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryTextColor,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (order.deliveryAddress.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        order.deliveryAddress,
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12.sp,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Safety Card
class _DeliverySafetyCard extends StatelessWidget {
  const _DeliverySafetyCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark
        ? AppColors.textPrimaryDark
        : const Color(0xFF1E1E1E);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38.r,
            height: 38.r,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_rounded,
              color: Colors.white,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: RichText(
              text: TextSpan(
                text: context.l10n.orderDeliveredProtectedWith,
                style: TextStyle(
                  color: primaryTextColor,
                  fontSize: 12.5.sp,
                  height: 1.3,
                ),
                children: [
                  TextSpan(
                    text: context.l10n.orderDeliveredFudronSafety,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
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
}

// Referral Banner
class _ReferralBannerCard extends ConsumerWidget {
  const _ReferralBannerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reward comes from the referral programme config; no made-up amount.
    final reward = ref.watch(referralDetailsProvider).value?.rewardAmount ?? 0;
    final headline = reward > 0
        ? context.l10n.orderDeliveredEarnUpTo('₹${reward.toStringAsFixed(0)}')
        : context.l10n.orderDeliveredEarnRewards;
    return InkWell(
      onTap: () {
        Haptics.medium();
        context.push(RouteNames.referral);
      },
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            Container(
              width: 44.r,
              height: 44.r,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: Colors.white,
                size: 24.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.orderDeliveredReferFriends,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.orderDeliveredReferNow,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: const Color(0xFF007A3D),
                    size: 18.sp,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
