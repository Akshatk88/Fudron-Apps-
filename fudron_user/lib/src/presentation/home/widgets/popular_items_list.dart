import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/food_model.dart';
import '../../../data/models/restaurant_model.dart';
import '../../branding/app_colors.dart';
import '../../cart/utils/cart_restaurant_guard.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../cart/widgets/floating_view_cart_bar.dart';
import '../../common_widgets/smart_image.dart';
import '../../common_widgets/restaurant_closed_overlay.dart';
import '../../navigation/route_names.dart';
import '../../restaurant/widgets/food_detail_sheet.dart';

class PopularItemsList extends ConsumerWidget {
  final List<FoodModel> foods;
  final List<RestaurantModel> restaurants;
  final GlobalKey<FloatingViewCartBarState>? cartBarKey;
  final VoidCallback? onAddToCartAnimationComplete;

  const PopularItemsList({
    super.key,
    required this.foods,
    this.restaurants = const [],
    this.cartBarKey,
    this.onAddToCartAnimationComplete,
  });

  /// Card width and total card height — sized to match content cleanly.
  static const double _cardWidth = 158;
  static const double _cardHeight = 206;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eligibleFoods = foods.where((f) => f.price <= 99.0).toList();
    if (eligibleFoods.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textLines = (13.sp + 11.sp + 14.sp) * 1.2;
    final textExtra =
        MediaQuery.textScalerOf(context).scale(textLines) - textLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: Logo 99 STORE + Subtitle + View All
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            children: [
              Container(
                width: 42.w,
                height: 42.h,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Center(
                  child: Text(
                    '99',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 19.sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.l10n.homeQuickDeliveryCaps,
                        style: TextStyle(
                          fontSize: 19.sp,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 15.sp,
                        ),
                        SizedBox(width: 3.w),
                        Flexible(
                          child: Text(
                            context.l10n.homeMealsAt99,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              InkWell(
                onTap: () {
                  Haptics.light();
                  context.push(RouteNames.store99);
                },
                child: Row(
                  children: [
                    Text(
                      context.l10n.viewAll,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15.sp,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primary,
                      size: 21.sp,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),

        // 2-row horizontal-scrolling grid
        SizedBox(
          height: (_cardHeight.h + textExtra) * 2 + 10.h,
          child: GridView.builder(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: eligibleFoods.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10.w,
              crossAxisSpacing: 10.h,
              mainAxisExtent: _cardWidth.w,
            ),
            itemBuilder: (context, index) {
              final food = eligibleFoods[index];
              RestaurantModel? owner;
              for (final r in restaurants) {
                if (r.id == food.restaurantId) {
                  owner = r;
                  break;
                }
              }
              return _Home99ProductCard(
                food: food,
                restaurant: owner,
                isDark: isDark,
                cartBarKey: cartBarKey,
                onAddToCartAnimationComplete: onAddToCartAnimationComplete,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Home99ProductCard extends ConsumerStatefulWidget {
  final FoodModel food;
  final RestaurantModel? restaurant;
  final bool isDark;
  final GlobalKey<FloatingViewCartBarState>? cartBarKey;
  final VoidCallback? onAddToCartAnimationComplete;

  const _Home99ProductCard({
    required this.food,
    this.restaurant,
    required this.isDark,
    this.cartBarKey,
    this.onAddToCartAnimationComplete,
  });

  @override
  ConsumerState<_Home99ProductCard> createState() => _Home99ProductCardState();
}

class _Home99ProductCardState extends ConsumerState<_Home99ProductCard> {
  final GlobalKey _imageKey = GlobalKey();

  Future<void> _handleFirstAddToCart() async {
    Haptics.light();
    await addFoodToCart(context, ref, widget.food);
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartViewModelProvider);

    // Find quantity and cart item ID for this food
    int quantity = 0;
    String? cartItemId;
    for (final item in cartState.items) {
      if (item.food.id == widget.food.id) {
        quantity = item.quantity;
        cartItemId = item.id;
        break;
      }
    }

    final secondary = widget.isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final hasQty = quantity > 0;

    return GestureDetector(
      onTap: () {
        Haptics.light();
        FoodDetailSheet.show(context, widget.food);
      },
      child: Container(
        decoration: BoxDecoration(
          color: widget.isDark ? AppColors.surfaceDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: widget.isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.shadow1,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image + rating badge (bottom-left) + animated add/counter button
            // (bottom-right).
            SizedBox(
              height: 120.h,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16.r),
                    ),
                    child: ClosedImage.forRestaurant(
                      restaurant: widget.restaurant,
                      child: SmartImage(
                        key: _imageKey,
                        url: widget.food.imageUrl,
                        category: ImageCategory.food,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  if (widget.food.rating > 0)
                    Positioned(
                      bottom: 6.h,
                      left: 6.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: Colors.white,
                              size: 13.sp,
                            ),
                            SizedBox(width: 2.w),
                            Text(
                              widget.food.rating.toStringAsFixed(1),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Animated Morphing Add / Counter Button matching design 100%
                  Positioned(
                    bottom: 6.h,
                    right: 6.w,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      width: hasQty ? 84.w : 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        color: widget.isDark
                            ? AppColors.surfaceDark
                            : Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(
                          color: hasQty
                              ? AppColors.primary
                              : (widget.isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          width: hasQty ? 1.2 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: widget.isDark ? 0.3 : 0.15,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutBack,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: anim,
                            child: FadeTransition(opacity: anim, child: child),
                          ),
                          child: !hasQty
                              ? InkWell(
                                  key: const ValueKey('home_99_add_btn'),
                                  onTap: _handleFirstAddToCart,
                                  borderRadius: BorderRadius.circular(18.r),
                                  child: Center(
                                    child: Icon(
                                      Icons.add,
                                      color: AppColors.primary,
                                      size: 23.sp,
                                    ),
                                  ),
                                )
                              : Row(
                                  key: const ValueKey('home_99_stepper'),
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    InkWell(
                                      onTap: cartItemId == null
                                          ? null
                                          : () {
                                              Haptics.light();
                                              ref
                                                  .read(
                                                    cartViewModelProvider
                                                        .notifier,
                                                  )
                                                  .updateQuantity(
                                                    cartItemId!,
                                                    quantity - 1,
                                                  );
                                            },
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(18.r),
                                        bottomLeft: Radius.circular(18.r),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4.w,
                                        ),
                                        child: Icon(
                                          Icons.remove,
                                          color: AppColors.primary,
                                          size: 18.sp,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$quantity',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15.sp,
                                      ),
                                    ),
                                    InkWell(
                                      onTap: cartItemId == null
                                          ? null
                                          : () {
                                              Haptics.light();
                                              ref
                                                  .read(
                                                    cartViewModelProvider
                                                        .notifier,
                                                  )
                                                  .updateQuantity(
                                                    cartItemId!,
                                                    quantity + 1,
                                                  );
                                            },
                                      borderRadius: BorderRadius.only(
                                        topRight: Radius.circular(18.r),
                                        bottomRight: Radius.circular(18.r),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4.w,
                                        ),
                                        child: Icon(
                                          Icons.add,
                                          color: AppColors.primary,
                                          size: 18.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Details — name, time, price.
            Padding(
              padding: EdgeInsets.fromLTRB(10.r, 8.r, 10.r, 8.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.food.name,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: widget.isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (widget.food.deliveryTime.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 12.sp,
                          color: secondary,
                        ),
                        SizedBox(width: 3.w),
                        Flexible(
                          child: Text(
                            widget.food.deliveryTime,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: secondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 3.h),
                  Text(
                    '₹${widget.food.price.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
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
