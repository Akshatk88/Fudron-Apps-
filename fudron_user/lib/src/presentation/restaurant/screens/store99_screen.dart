import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import '../../common_widgets/app_refresh_indicator.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/food_model.dart';
import '../../../domain/model/store99_product.dart';
import '../../branding/app_colors.dart';
import '../../cart/utils/cart_restaurant_guard.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../cart/widgets/floating_view_cart_bar.dart';
import '../../common_widgets/collapsing_header_delegate.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../common_widgets/smart_image.dart';
import '../../home/viewmodels/veg_filter_provider.dart';
import '../../home/widgets/mockup_scale.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/store99_state.dart';
import '../viewmodels/store99_viewmodel.dart';
import '../widgets/food_detail_sheet.dart';
import '../../../core/utils/localizations.dart';

/// The 99 Store promo landing screen.
class Store99Screen extends ConsumerStatefulWidget {
  const Store99Screen({super.key});

  @override
  ConsumerState<Store99Screen> createState() => _Store99ScreenState();
}

class _Store99ScreenState extends ConsumerState<Store99Screen> {
  /// Hero height as a fraction of the screen width.
  static const double _bannerAspect = 0.5;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey<FloatingViewCartBarState> _cartBarKey =
      GlobalKey<FloatingViewCartBarState>();
  final Map<String, GlobalKey> _dishImageKeys = {};

  bool _headerCollapsed = false;

  double get _iconRowHeight => 56.h;
  // Title and cuisine rows never shorter than their text at the user's text
  // size (the design-size values win at 1.0).
  double get _titleHeight =>
      math.max(24.h, MediaQuery.textScalerOf(context).scale(18.sp * 1.2));
  double get _cuisinesRowHeight => math.max(
    96.h,
    64.r + 6.r + 4 + 4.h + MediaQuery.textScalerOf(context).scale(12.sp * 1.2),
  );
  double get _blockInnerGap => 10.h;
  double get _stickyBlockHeight =>
      _iconRowHeight +
      _blockInnerGap +
      _titleHeight +
      _blockInnerGap +
      _cuisinesRowHeight;
  double get _bannerToBlockOverlap => 20.h;
  double get _collapsedTopPadding => 8.h;
  double get _shadowRoom => 8.h;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(store99ViewModelProvider.notifier).loadMoreProducts();
    }
    final bannerHeight = MediaQuery.of(context).size.width * _bannerAspect;
    final headerRange =
        bannerHeight - _bannerToBlockOverlap - _collapsedTopPadding;
    final collapsed = _scrollController.offset > headerRange * 0.7;
    if (collapsed != _headerCollapsed) {
      setState(() => _headerCollapsed = collapsed);
    }
  }

  Future<void> _handleFirstAddToCart({
    required String imageKeyId,
    required FoodModel food,
  }) async {
    Haptics.light();
    await addFoodToCart(context, ref, food);
  }

  int _getQuantity(CartState cartState, String productId) {
    for (final item in cartState.items) {
      if (item.food.id == productId) return item.quantity;
    }
    return 0;
  }

  String? _getCartItemId(CartState cartState, String productId) {
    for (final item in cartState.items) {
      if (item.food.id == productId) return item.id;
    }
    return null;
  }

  void _onProductTap(Store99Product product) {
    Haptics.light();
    FoodDetailSheet.show(context, product.toFoodModel());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final storeState = ref.watch(store99ViewModelProvider);
    final cartState = ref.watch(cartViewModelProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    final topInset = MediaQuery.of(context).padding.top;
    final bannerHeight = screenWidth * _bannerAspect;
    final expandedBlockTop = bannerHeight - _bannerToBlockOverlap;
    final collapsedBlockTop = topInset + _collapsedTopPadding;
    final expandedHeaderExtent =
        expandedBlockTop + _stickyBlockHeight + _shadowRoom;
    final collapsedHeaderExtent =
        collapsedBlockTop + _stickyBlockHeight + _shadowRoom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (_headerCollapsed && !isDark)
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child:
                        storeState.isLoading && storeState.exploreDishes.isEmpty
                        ? Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          )
                        : AppRefreshIndicator(
                            onRefresh: () async {
                              await ref
                                  .read(store99ViewModelProvider.notifier)
                                  .loadInitialData();
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverPersistentHeader(
                                  pinned: true,
                                  delegate: CollapsingHeaderDelegate(
                                    expandedExtent: expandedHeaderExtent,
                                    collapsedExtent: collapsedHeaderExtent,
                                    expandedBlockTop: expandedBlockTop,
                                    collapsedBlockTop: collapsedBlockTop,
                                    blockHeight: _stickyBlockHeight,
                                    backdropColor: isDark
                                        ? AppColors.backgroundDark
                                        : AppColors.backgroundLight,
                                    bannerDriftUp: 20.h,
                                    banner: _buildHero(bannerHeight),
                                    stickyBlock: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          height: _iconRowHeight,
                                          child: _buildIconRow(context, isDark),
                                        ),
                                        SizedBox(height: _blockInnerGap),
                                        SizedBox(
                                          height: _titleHeight,
                                          child: _buildSectionTitle(
                                            context,
                                            context.l10n.store99PopularCuisines,
                                            isDark,
                                            onViewAll:
                                                storeState.cuisines.isEmpty
                                                ? null
                                                : () => _showAllCuisines(
                                                    context,
                                                    storeState,
                                                    isDark,
                                                  ),
                                          ),
                                        ),
                                        SizedBox(height: _blockInnerGap),
                                        SizedBox(
                                          height: _cuisinesRowHeight,
                                          child: _buildCuisines(
                                            context,
                                            storeState,
                                            isDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.only(bottom: 120.h),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(height: 24.h - _shadowRoom),

                                        if (storeState.exploreDishes.any(
                                          (d) => d.isQuickDelivery,
                                        )) ...[
                                          _buildSectionTitle(
                                            context,
                                            context.l10n.store99QuickDelivery,
                                            isDark,
                                          ),
                                          SizedBox(height: 14.h),
                                          _buildQuickDeliveryDishes(
                                            context,
                                            storeState,
                                            cartState,
                                            isDark,
                                          ),
                                          SizedBox(height: 24.h),
                                        ],

                                        // Trending dishes
                                        if (storeState
                                            .trendingDishes
                                            .isNotEmpty) ...[
                                          _buildSectionTitle(
                                            context,
                                            context
                                                .l10n
                                                .store99TrendingDishesNearYou,
                                            isDark,
                                          ),
                                          SizedBox(height: 14.h),
                                          _buildTrendingDishes(
                                            context,
                                            storeState,
                                            cartState,
                                            isDark,
                                          ),
                                          SizedBox(height: 24.h),
                                        ],

                                        // Top Brands
                                        if (storeState.brands.isNotEmpty) ...[
                                          _buildSectionTitle(
                                            context,
                                            context
                                                .l10n
                                                .store99BigSavingsTopBrands,
                                            isDark,
                                            onViewAll: () => _showAllBrands(
                                              context,
                                              storeState,
                                              isDark,
                                            ),
                                          ),
                                          SizedBox(height: 14.h),
                                          _buildBrands(
                                            context,
                                            storeState,
                                            isDark,
                                          ),
                                          SizedBox(height: 28.h),
                                        ],

                                        // Explore Grid
                                        _buildSectionTitle(
                                          context,
                                          context.l10n.store99ExploreMeals,
                                          isDark,
                                        ),
                                        SizedBox(height: 14.h),
                                        _buildExploreGrid(
                                          context,
                                          storeState,
                                          cartState,
                                          isDark,
                                        ),

                                        // Pagination
                                        if (storeState.isLoadingMore)
                                          Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 20.h,
                                              horizontal: 20.w,
                                            ),
                                            child: const SkeletonFoodItemCard(),
                                          ),

                                        SizedBox(height: 20.h),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),

              // Floating View Cart Bar
              FloatingViewCartBar(
                key: _cartBarKey,
                // The body's SafeArea skips the bottom, so clear the nav bar
                // here.
                bottomOffset: 24 + MediaQuery.viewPaddingOf(context).bottom,
                onTap: () {
                  Haptics.light();
                  context.go(RouteNames.cart);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER

  /// The red hero above the sticky back/search row.
  Widget _buildHero(double height) {
    final topInset = MediaQuery.of(context).padding.top;
    Widget bubble(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(AppColors.primary, Colors.white, 0.06)!,
                    Color.lerp(AppColors.primary, Colors.black, 0.22)!,
                  ],
                ),
              ),
            ),
          ),
          Positioned(right: -70.mk, top: -50.mk, child: bubble(300.mk, 0.10)),
          Positioned(right: 70.mk, bottom: 30.mk, child: bubble(130.mk, 0.08)),
          Positioned(left: -60.mk, bottom: -70.mk, child: bubble(220.mk, 0.07)),
          Positioned(
            right: 34.mk,
            top: topInset + 20.mk,
            child: const _Meals99Hero(),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24.mk, topInset + 30.mk, 24.mk, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.mk,
                    vertical: 7.mk,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(30.mk),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 20.mk,
                        color: Colors.white,
                      ),
                      SizedBox(width: 6.mk),
                      Text(
                        context.l10n.store99QuickDeliveryCaps,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.mkSp,
                          height: 1.2,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.mk),
                Text(
                  context.l10n.store99MealsAt99,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40.mkSp,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6.mk),
                SizedBox(
                  width: 300.mk,
                  child: Text(
                    context.l10n.store99HeroSubtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 17.mkSp,
                      height: 1.3,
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

  Widget _buildIconRow(BuildContext context, bool isDark) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: Row(
        children: [
          _buildCircleIconButton(
            icon: Icons.arrow_back,
            isDark: isDark,
            onTap: () {
              Haptics.light();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(RouteNames.home);
              }
            },
          ),
          SizedBox(width: 10.w),
          Expanded(child: _buildSearchBar(context, isDark)),
        ],
      ),
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          shape: BoxShape.circle,
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.shadow1,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Icon(
          icon,
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
          size: 20.sp,
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () {
        Haptics.light();
        context.push(RouteNames.search);
      },
      child: Container(
        height: 40.r,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.shadow1,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.search,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              size: 20.sp,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                context.l10n.store99SearchHint,
                style: TextStyle(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SECTIONS

  Widget _buildSectionTitle(
    BuildContext context,
    String title,
    bool isDark, {
    VoidCallback? onViewAll,
  }) {
    final theme = Theme.of(context);
    final titleStyle =
        theme.textTheme.displaySmall?.copyWith(
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        ) ??
        TextStyle(
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onViewAll != null)
            GestureDetector(
              onTap: () {
                Haptics.light();
                onViewAll();
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(left: 8.w),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.viewAll,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18.sp,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Full list for a horizontally-scrolling section.
  void _showAllSheet({
    required BuildContext context,
    required String title,
    required bool isDark,
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
  }) {
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (ctx, scrollController) => Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10.h),
                child: Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.borderDark : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16.h,
                    crossAxisSpacing: 12.w,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: itemCount,
                  itemBuilder: itemBuilder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllCuisines(
    BuildContext context,
    Store99State storeState,
    bool isDark,
  ) {
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    _showAllSheet(
      context: context,
      title: context.l10n.store99AllCuisines,
      isDark: isDark,
      itemCount: storeState.cuisines.length,
      itemBuilder: (ctx, index) {
        final cuisine = storeState.cuisines[index];
        final isSelected = cuisine.id == storeState.selectedCuisineId;
        return GestureDetector(
          onTap: () {
            Haptics.light();
            ref
                .read(store99ViewModelProvider.notifier)
                .selectCuisine(cuisine.id);
            Navigator.pop(ctx);
          },
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(3.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : (isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: _placeholderImage(
                  assetPath: cuisine.imagesPath,
                  fallbackIcon: Icons.restaurant,
                  height: 58.r,
                  width: 58.r,
                  shape: BoxShape.circle,
                  background: Colors.transparent,
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(height: 6.h),
              Flexible(
                child: Text(
                  cuisine.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: isSelected ? AppColors.primary : secondaryTextColor,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAllBrands(
    BuildContext context,
    Store99State storeState,
    bool isDark,
  ) {
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    _showAllSheet(
      context: context,
      title: context.l10n.store99AllBrands,
      isDark: isDark,
      itemCount: storeState.brands.length,
      itemBuilder: (ctx, index) {
        final brand = storeState.brands[index];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _placeholderImage(
              assetPath: brand.imageUrl,
              fallbackIcon: Icons.storefront,
              height: 58.r,
              width: 58.r,
              shape: BoxShape.circle,
              background: isDark ? AppColors.cardDark : const Color(0xFFF5F5F5),
              border: Border.all(
                color: isDark ? AppColors.borderDark : const Color(0xFFEEEEEE),
              ),
            ),
            SizedBox(height: 6.h),
            Flexible(
              child: Text(
                brand.label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.sp, color: secondaryTextColor),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCuisines(
    BuildContext context,
    Store99State storeState,
    bool isDark,
  ) {
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return SizedBox(
      height: _cuisinesRowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: storeState.cuisines.length,
        separatorBuilder: (context, index) => SizedBox(width: 12.w),
        itemBuilder: (context, index) {
          final cuisine = storeState.cuisines[index];
          final isSelected = cuisine.id == storeState.selectedCuisineId;

          return GestureDetector(
            onTap: () {
              Haptics.light();
              ref
                  .read(store99ViewModelProvider.notifier)
                  .selectCuisine(cuisine.id);
            },
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(3.r),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                    border: isSelected
                        ? Border.all(color: AppColors.primary, width: 2)
                        : Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                            width: 1,
                          ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _placeholderImage(
                        assetPath: cuisine.imagesPath,
                        fallbackIcon: Icons.restaurant,
                        height: 64.r,
                        width: 64.r,
                        shape: BoxShape.circle,
                        background: Colors.transparent,
                        fit: BoxFit.contain,
                      ),
                      if (isSelected)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            padding: EdgeInsets.all(2.r),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 10.sp,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 4.h),
                Flexible(
                  child: Text(
                    cuisine.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.primary
                          : secondaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickDeliveryDishes(
    BuildContext context,
    Store99State storeState,
    CartState cartState,
    bool isDark,
  ) {
    final isVegOnly = ref.watch(vegFilterProvider);
    final eligibleDishes = storeState.exploreDishes
        .where((d) => d.isQuickDelivery)
        .toList();
    final list = isVegOnly
        ? eligibleDishes.where((d) => d.isVeg).toList()
        : eligibleDishes;

    if (list.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 115.w + 145.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: list.length,
        separatorBuilder: (context, index) => SizedBox(width: 14.w),
        itemBuilder: (context, index) {
          final dish = list[index];
          return _buildDishCard(
            context,
            dish,
            cartState,
            isDark,
            keyPrefix: 'quick',
          );
        },
      ),
    );
  }

  Widget _buildTrendingDishes(
    BuildContext context,
    Store99State storeState,
    CartState cartState,
    bool isDark,
  ) {
    final isVegOnly = ref.watch(vegFilterProvider);
    final eligibleDishes = storeState.trendingDishes
        .where((d) => d.price <= 99.0)
        .toList();
    final list = isVegOnly
        ? eligibleDishes.where((d) => d.isVeg).toList()
        : eligibleDishes;

    if (list.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 115.w + 145.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: list.length,
        separatorBuilder: (context, index) => SizedBox(width: 14.w),
        itemBuilder: (context, index) {
          final dish = list[index];
          return _buildDishCard(context, dish, cartState, isDark);
        },
      ),
    );
  }

  Widget _buildDishCard(
    BuildContext context,
    Store99Product dish,
    CartState cartState,
    bool isDark, {
    String keyPrefix = 'trend',
  }) {
    final quantity = _getQuantity(cartState, dish.id);
    final cartItemId = _getCartItemId(cartState, dish.id);

    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return GestureDetector(
      onTap: () => _onProductTap(dish),
      child: SizedBox(
        width: 120.w,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _placeholderImage(
                  key: _dishImageKeys.putIfAbsent(
                    '${keyPrefix}_${dish.id}',
                    () => GlobalKey(),
                  ),
                  assetPath: dish.imageUrl,
                  fallbackIcon: Icons.fastfood,
                  height: 115.w,
                  width: 120.w,
                  borderRadius: BorderRadius.circular(16.r),
                  background: isDark
                      ? AppColors.cardDark
                      : const Color(0xFFF0F0F0),
                ),
                Positioned(
                  right: 4.w,
                  bottom: -8.h,
                  child: _buildMorphingQuantityButton(
                    quantity: quantity,
                    isDark: isDark,
                    onAdd: () => _handleFirstAddToCart(
                      imageKeyId: 'trend_${dish.id}',
                      food: dish.toFoodModel(),
                    ),
                    onIncrement: cartItemId == null
                        ? null
                        : () {
                            Haptics.light();
                            ref
                                .read(cartViewModelProvider.notifier)
                                .updateQuantity(cartItemId, quantity + 1);
                          },
                    onDecrement: cartItemId == null
                        ? null
                        : () {
                            Haptics.light();
                            ref
                                .read(cartViewModelProvider.notifier)
                                .updateQuantity(cartItemId, quantity - 1);
                          },
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            SizedBox(
              // Two name lines at the user's text size (32.h at 1.0).
              height: math.max(
                32.h,
                MediaQuery.textScalerOf(context).scale(12.sp * 1.2) * 2,
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(right: 4.w),
                        child: _buildVegIcon(dish.isVeg, size: 10),
                      ),
                    ),
                    TextSpan(text: dish.name),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  height: 1.2,
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (dish.originalPrice != null) ...[
                  Flexible(
                    child: Text(
                      '₹${dish.originalPrice!.toStringAsFixed(0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: secondaryColor,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                ],
                _buildPriceTag(dish.price.toInt(), fontSize: 13),
              ],
            ),
            SizedBox(height: 8.h),
            if (dish.rating > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      color: AppColors.success,
                      size: 11.sp,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      '${dish.rating} (${dish.ratingCount})',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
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

  Widget _buildBrands(
    BuildContext context,
    Store99State storeState,
    bool isDark,
  ) {
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return SizedBox(
      height: 90.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: storeState.brands.length,
        separatorBuilder: (context, index) => SizedBox(width: 20.w),
        itemBuilder: (context, index) {
          final brand = storeState.brands[index];
          return Column(
            children: [
              _placeholderImage(
                assetPath: brand.imageUrl,
                fallbackIcon: Icons.storefront,
                height: 56.r,
                width: 56.r,
                shape: BoxShape.circle,
                background: isDark
                    ? AppColors.cardDark
                    : const Color(0xFFF5F5F5),
                border: Border.all(
                  color: isDark
                      ? AppColors.borderDark
                      : const Color(0xFFEEEEEE),
                ),
              ),
              SizedBox(height: 6.h),
              // Capped so a long brand name ellipsizes instead of stretching
              // its slot across the strip.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 80.w),
                child: Text(
                  brand.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.sp, color: secondaryTextColor),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildExploreGrid(
    BuildContext context,
    Store99State storeState,
    CartState cartState,
    bool isDark,
  ) {
    final isVegOnly = ref.watch(vegFilterProvider);
    final eligibleExplore = storeState.exploreDishes
        .where((d) => d.price <= 99.0)
        .toList();
    final exploreList = isVegOnly
        ? eligibleExplore.where((d) => d.isVeg).toList()
        : eligibleExplore;

    if (exploreList.isEmpty && !storeState.isLoading) {
      final secondaryColor = isDark
          ? AppColors.textSecondaryDark
          : AppColors.textSecondaryLight;
      final primaryTextColor = isDark
          ? AppColors.textPrimaryDark
          : AppColors.textPrimaryLight;

      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48.h, horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64.r,
                height: 64.r,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_offer_outlined,
                  color: AppColors.primary,
                  size: 32.sp,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                context.l10n.store99NoDeals,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.h),
              Text(
                context.l10n.store99CheckBackSoon,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: secondaryColor,
                  height: 1.3,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: exploreList.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14.w,
          mainAxisSpacing: 18.h,
          childAspectRatio: 0.58,
        ),
        itemBuilder: (context, index) {
          final dish = exploreList[index];
          return _buildGridDishCard(context, dish, cartState, isDark);
        },
      ),
    );
  }

  Widget _buildGridDishCard(
    BuildContext context,
    Store99Product dish,
    CartState cartState,
    bool isDark,
  ) {
    final quantity = _getQuantity(cartState, dish.id);
    final cartItemId = _getCartItemId(cartState, dish.id);

    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return GestureDetector(
      onTap: () => _onProductTap(dish),
      child: Container(
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.shadow1,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
          border: isDark
              ? Border.all(color: AppColors.borderDark, width: 1)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: SizedBox(
                height: 120.w,
                width: double.infinity,
                child: _placeholderImage(
                  key: _dishImageKeys.putIfAbsent(
                    'grid_${dish.id}',
                    () => GlobalKey(),
                  ),
                  assetPath: dish.imageUrl,
                  fallbackIcon: Icons.fastfood,
                  height: 120.w,
                  width: double.infinity,
                  background: isDark
                      ? AppColors.surfaceDark
                      : const Color(0xFFF0F0F0),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 2.h),
                  child: _buildVegIcon(dish.isVeg, size: 11),
                ),
                SizedBox(width: 4.w),
                Expanded(
                  child: Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            if (dish.rating > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      color: AppColors.success,
                      size: 11.sp,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      '${dish.rating} (${dish.ratingCount})',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (dish.originalPrice != null) ...[
                      Text(
                        '₹${dish.originalPrice!.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: secondaryColor,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                    _buildPriceTag(dish.price.toInt(), fontSize: 14),
                  ],
                ),
                const Spacer(),
                _buildGridMorphingButton(
                  quantity: quantity,
                  isDark: isDark,
                  onAdd: () => _handleFirstAddToCart(
                    imageKeyId: 'grid_${dish.id}',
                    food: dish.toFoodModel(),
                  ),
                  onIncrement: cartItemId == null
                      ? null
                      : () {
                          Haptics.light();
                          ref
                              .read(cartViewModelProvider.notifier)
                              .updateQuantity(cartItemId, quantity + 1);
                        },
                  onDecrement: cartItemId == null
                      ? null
                      : () {
                          Haptics.light();
                          ref
                              .read(cartViewModelProvider.notifier)
                              .updateQuantity(cartItemId, quantity - 1);
                        },
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Spacer(),
                Text(
                  dish.deliveryTime,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    color: secondaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // SHARED WIDGET HELPERS

  Widget _buildMorphingQuantityButton({
    required int quantity,
    required bool isDark,
    required VoidCallback onAdd,
    required VoidCallback? onIncrement,
    required VoidCallback? onDecrement,
  }) {
    final bool hasQty = quantity > 0;
    final double width = hasQty ? 68.w : 28.r;
    final double height = 28.r;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: hasQty
              ? AppColors.primary
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
          width: hasQty ? 1.2 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.15),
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
                  key: const ValueKey('circle_plus'),
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(14.r),
                  child: Center(
                    child: Icon(
                      Icons.add,
                      color: AppColors.primary,
                      size: 18.sp,
                    ),
                  ),
                )
              : Row(
                  key: const ValueKey('pill_stepper'),
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: onDecrement,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(14.r),
                        bottomLeft: Radius.circular(14.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        child: Icon(
                          Icons.remove,
                          color: AppColors.primary,
                          size: 14.sp,
                        ),
                      ),
                    ),
                    Text(
                      '$quantity',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5.sp,
                      ),
                    ),
                    InkWell(
                      onTap: onIncrement,
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(14.r),
                        bottomRight: Radius.circular(14.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        child: Icon(
                          Icons.add,
                          color: AppColors.primary,
                          size: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildGridMorphingButton({
    required int quantity,
    required bool isDark,
    required VoidCallback onAdd,
    required VoidCallback? onIncrement,
    required VoidCallback? onDecrement,
  }) {
    final bool hasQty = quantity > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      constraints: BoxConstraints(minHeight: 30.h),
      padding: EdgeInsets.symmetric(horizontal: hasQty ? 6.w : 14.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border.all(
          color: hasQty
              ? AppColors.primary
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
          width: hasQty ? 1.2 : 1.0,
        ),
        borderRadius: BorderRadius.circular(8.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: !hasQty
              ? InkWell(
                  key: const ValueKey('grid_add_btn'),
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(8.r),
                  child: Center(
                    child: Text(
                      context.l10n.add,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
              : Row(
                  key: const ValueKey('grid_pill_stepper'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onDecrement,
                      borderRadius: BorderRadius.circular(6.r),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 3.w,
                          vertical: 2.h,
                        ),
                        child: Icon(
                          Icons.remove,
                          color: AppColors.primary,
                          size: 14.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Text(
                      '$quantity',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    InkWell(
                      onTap: onIncrement,
                      borderRadius: BorderRadius.circular(6.r),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 3.w,
                          vertical: 2.h,
                        ),
                        child: Icon(
                          Icons.add,
                          color: AppColors.primary,
                          size: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildVegIcon(bool isVeg, {double size = 10}) {
    final color = isVeg ? const Color(0xFF2E8B57) : const Color(0xFFB33A3A);
    return Container(
      width: size.sp,
      height: size.sp,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(2.r),
      ),
      alignment: Alignment.center,
      child: Container(
        width: (size * 0.4).sp,
        height: (size * 0.4).sp,
        decoration: BoxDecoration(
          color: color,
          shape: isVeg ? BoxShape.circle : BoxShape.rectangle,
        ),
      ),
    );
  }

  /// "Sold by" line on a ₹99 dish card: which restaurant the dish is from, with
  /// a store icon so it reads as the seller, not a dish detail.
  Widget _buildPriceTag(int price, {double fontSize = 11}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4.r),
      ),
      child: Text(
        '₹$price',
        style: TextStyle(
          fontSize: fontSize.sp,
          fontWeight: FontWeight.w900,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _placeholderImage({
    Key? key,
    required String assetPath,
    required IconData fallbackIcon,
    required double height,
    double? width,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
    Color background = const Color(0xFFF5F5F5),
    BoxBorder? border,
    BoxFit fit = BoxFit.cover,
  }) {
    return Container(
      key: key,
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: background,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle ? borderRadius : null,
        border: border,
      ),
      clipBehavior: Clip.antiAlias,
      child: SmartImage(
        url: assetPath,
        category: ImageCategory.food,
        fit: fit,
        width: width,
        height: height,
      ),
    );
  }
}

/// The picture on the "Meals at ₹99" banner.
class _Meals99Hero extends StatefulWidget {
  const _Meals99Hero();

  @override
  State<_Meals99Hero> createState() => _Meals99HeroState();
}

class _Meals99HeroState extends State<_Meals99Hero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = 150.mk;
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/gif/meals_99.gif',
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_c.value);
            return Transform.translate(
              offset: Offset(0, (t - 0.5) * 14.mk),
              child: Transform.rotate(
                angle: (t - 0.5) * 0.18,
                child: Icon(
                  Icons.ramen_dining_rounded,
                  size: size,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
