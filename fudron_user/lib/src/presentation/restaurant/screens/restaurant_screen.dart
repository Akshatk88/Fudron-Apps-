import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import 'dart:developer' as developer;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/utils/map_styles.dart';
import '../../../domain/service/deep_link_service.dart';
import '../../../data/models/food_model.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../domain/model/restaurant_menu_category.dart';
import '../../../domain/service/restaurant_service.dart';
import '../../branding/app_colors.dart';
import '../../cart/utils/cart_restaurant_guard.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../cart/widgets/floating_view_cart_bar.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../common_widgets/smart_image.dart';
import '../../common_widgets/restaurant_closed_overlay.dart';
import '../../favorites/viewmodels/favorites_viewmodel.dart';
import '../../home/widgets/restaurant_map_pins.dart';
import '../../navigation/route_names.dart';
import '../../search/widgets/voice_search_dialog.dart';
import '../viewmodels/restaurant_state.dart';
import '../viewmodels/restaurant_viewmodel.dart';
import '../widgets/food_detail_sheet.dart';
import 'restaurant_location_map_screen.dart';
import 'package:geolocator/geolocator.dart';
import '../../../di/location_providers.dart';
import '../widgets/restaurant_reviews_sheet.dart';

class RestaurantScreen extends ConsumerStatefulWidget {
  final RestaurantModel? restaurant;

  const RestaurantScreen({super.key, this.restaurant});

  @override
  ConsumerState<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends ConsumerState<RestaurantScreen> {
  static const Color _priceGreen = Color(0xFF1FA855);

  late final TextEditingController _searchController;
  final GlobalKey<FloatingViewCartBarState> _cartBarKey =
      GlobalKey<FloatingViewCartBarState>();
  final Map<String, GlobalKey> _dishImageKeys = {};

  // Category jump-navigation (chip bar <-> menu sections)
  final ScrollController _scrollController = ScrollController();
  final ScrollController _chipScrollController = ScrollController();
  final GlobalKey _topAnchorKey = GlobalKey();
  final Map<String, GlobalKey> _sectionKeys = {};
  final Map<String, GlobalKey> _chipKeys = {};
  final Set<String> _collapsedSubCategories = {};
  String _activeCategoryId = 'all';
  bool _isAutoScrolling = false;
  List<String> _lastSectionOrder = [];

  double get _categoryBarHeight => 56.h;

  /// Everything pinned over the top of the menu scroll view: the collapsed map
  /// bar, the search bar and — when there is more than one — the category
  /// chips.
  double _pinnedHeaderHeight(BuildContext context) {
    final hasChips =
        ref.read(restaurantViewModelProvider).categories.length > 1;
    return MediaQuery.of(context).padding.top +
        kToolbarHeight +
        58.h +
        (hasChips ? _categoryBarHeight : 0);
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController.addListener(_onMainScroll);

    Future.microtask(() {
      Haptics.light();
      final targetRestaurant = widget.restaurant;
      if (targetRestaurant == null) return;
      ref.read(restaurantViewModelProvider.notifier).loadMenu(targetRestaurant);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _chipScrollController.dispose();
    super.dispose();
  }

  // CATEGORY JUMP NAVIGATION

  void _onCategoryChipTap(String categoryId) {
    Haptics.light();
    setState(() => _activeCategoryId = categoryId);

    final targetKey = categoryId == 'all'
        ? _topAnchorKey
        : _sectionKeys[categoryId];
    final targetContext = targetKey?.currentContext;
    if (targetContext != null) {
      _isAutoScrolling = true;
      // Land just below the pinned bars, not under them.
      final viewportHeight = Scrollable.maybeOf(
        targetContext,
      )?.context.size?.height;
      final alignment = (viewportHeight == null || viewportHeight <= 0)
          ? 0.0
          : (_pinnedHeaderHeight(context) / viewportHeight).clamp(0.0, 0.6);
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: alignment,
      ).then((_) {
        if (mounted) _isAutoScrolling = false;
      });
    }
    _ensureChipVisible(categoryId);
  }

  void _ensureChipVisible(String categoryId) {
    final chipContext = _chipKeys[categoryId]?.currentContext;
    if (chipContext == null) return;

    // Scope to the horizontal chip Scrollable only.
    final horizontalScrollable = Scrollable.maybeOf(
      chipContext,
      axis: Axis.horizontal,
    );
    final renderObject = chipContext.findRenderObject();
    if (horizontalScrollable == null || renderObject == null) return;

    horizontalScrollable.position.ensureVisible(
      renderObject,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      alignment: 0.5,
    );
  }

  void _onMainScroll() {
    if (_isAutoScrolling || !mounted || _lastSectionOrder.isEmpty) return;

    final topThreshold = _pinnedHeaderHeight(context) + 4.h;
    String newActive = 'all';
    for (final id in _lastSectionOrder) {
      final ctx = _sectionKeys[id]?.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top <= topThreshold) {
        newActive = id;
      } else {
        break;
      }
    }

    if (newActive != _activeCategoryId) {
      setState(() => _activeCategoryId = newActive);
      _ensureChipVisible(newActive);
    }
  }

  int _getQuantity(CartState cartState, String foodId) {
    for (final item in cartState.items) {
      if (item.food.id == foodId) return item.quantity;
    }
    return 0;
  }

  String? _getCartItemId(CartState cartState, String foodId) {
    for (final item in cartState.items) {
      if (item.food.id == foodId) return item.id;
    }
    return null;
  }

  /// Distance to [r] in km, or null when it genuinely cannot be worked out.
  double? _resolvedDistanceKm(RestaurantModel r) {
    if (r.distanceKm > 0) return r.distanceKm;

    final rLat = r.latitude;
    final rLng = r.longitude;
    final me = ref.watch(userLatLngProvider).value;
    if (rLat == null || rLng == null || me == null) return null;

    final km = Geolocator.distanceBetween(me.lat, me.lng, rLat, rLng) / 1000;
    return km > 0 ? km : null;
  }

  @override
  Widget build(BuildContext context) {
    final restaurantState = ref.watch(restaurantViewModelProvider);
    final cartState = ref.watch(cartViewModelProvider);
    final currentRestaurant = restaurantState.restaurant ?? widget.restaurant;

    if (currentRestaurant == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text(context.l10n.restaurantMenuUnavailable)),
      );
    }

    final isFavorite = ref.watch(
      favoritesViewModelProvider.select(
        (s) => s.value?.restaurantIds.contains(currentRestaurant.id) ?? false,
      ),
    );

    final groupedByCategory = restaurantState.isLoading
        ? const <String, List<FoodModel>>{}
        : ref
              .read(restaurantViewModelProvider.notifier)
              .groupFilteredByCategory();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : Colors.white,
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              Column(
                children: [
                  // REFRESHABLE MENU CONTENT AREA
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        Haptics.light();
                        await ref
                            .read(restaurantViewModelProvider.notifier)
                            .loadMenu(currentRestaurant, isRefresh: true);
                      },
                      color: AppColors.primary,
                      backgroundColor: isDark
                          ? AppColors.cardDark
                          : Colors.white,
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          // Map of the restaurant's location, collapsing into a
                          // red bar (back / name / share / favourite) on
                          // scroll.
                          _buildMapAppBar(
                            context,
                            currentRestaurant,
                            isFavorite,
                          ),

                          // Name, rating, delivery time and offer.
                          SliverToBoxAdapter(
                            child: _buildInfoCard(context, currentRestaurant),
                          ),

                          // Sticky Premium Search Bar
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _StickySearchBarDelegate(
                              child: _buildSearchBar(
                                context,
                                currentRestaurant,
                                restaurantState,
                              ),
                              topPadding: 0,
                            ),
                          ),

                          // Sticky Category Chip Bar
                          if (restaurantState.categories.length > 1)
                            SliverPersistentHeader(
                              pinned: true,
                              delegate: _StickyCategoryBarDelegate(
                                child: _buildCategoryChipsBar(
                                  context,
                                  restaurantState,
                                ),
                                barHeight: _categoryBarHeight,
                              ),
                            ),

                          // Main Content Body
                          SliverToBoxAdapter(
                            child: restaurantState.isLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Column(
                                      children: [
                                        SkeletonFoodItemCard(),
                                        SkeletonFoodItemCard(),
                                        SkeletonFoodItemCard(),
                                      ],
                                    ),
                                  )
                                : Column(
                                    children: [
                                      SizedBox(height: 12.h),
                                      // Segmented Filter (All | Veg | Non-Veg),
                                      // only when the menu has both kinds.
                                      if (restaurantState.allItems.any(
                                            (f) => f.isVeg,
                                          ) &&
                                          restaurantState.allItems.any(
                                            (f) => !f.isVeg,
                                          )) ...[
                                        _buildSegmentedFilter(
                                          context,
                                          restaurantState,
                                        ),
                                        SizedBox(height: 20.h),
                                      ] else
                                        SizedBox(height: 8.h),
                                      // Dishes grouped into jump-to category
                                      // sections
                                      _buildCategorySections(
                                        context,
                                        restaurantState.categories,
                                        groupedByCategory,
                                        cartState,
                                      ),
                                      SizedBox(height: 110.h),
                                    ],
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
                onTap: () {
                  Haptics.light();
                  context.go(RouteNames.cart);
                },
              ),

              // Floating MENU Button
              Positioned(
                right: 20.w,
                bottom: cartState.items.isNotEmpty ? 90.h : 20.h,
                child: _buildFloatingMenuButton(context, restaurantState),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // MAP HEADER

  /// Height of the map header when fully expanded.
  double get _mapHeight => 250.h;

  /// The collapsing header: a map of the restaurant's location that shrinks
  /// into a red bar (back, name, share, favourite) as the menu scrolls up.
  Widget _buildMapAppBar(
    BuildContext context,
    RestaurantModel restaurant,
    bool isFavorite,
  ) {
    final topInset = MediaQuery.of(context).padding.top;
    final collapsedHeight = topInset + kToolbarHeight;

    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.primary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24.r)),
      ),
      expandedHeight: _mapHeight,
      leadingWidth: 64,
      leading: Center(
        child: _circleAction(
          icon: Icons.arrow_back,
          onTap: () {
            Haptics.light();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.home);
            }
          },
        ),
      ),
      actions: [
        _circleAction(
          icon: Icons.share_outlined,
          onTap: () {
            Haptics.light();
            final text = DeepLinkService.generateRestaurantShareText(
              restaurantName: restaurant.name,
              restaurantId: restaurant.id,
              cuisines: restaurant.tags.join(', '),
            );
            SharePlus.instance.share(ShareParams(text: text));
          },
        ),
        const SizedBox(width: 10),
        _circleAction(
          icon: isFavorite ? Icons.favorite : Icons.favorite_border,
          iconColor: isFavorite ? const Color(0xFFFF4B72) : null,
          onTap: () {
            Haptics.medium();
            ref
                .read(favoritesViewModelProvider.notifier)
                .toggle(restaurant.id, restaurant);
          },
        ),
        const SizedBox(width: 14),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final range = _mapHeight - collapsedHeight;
          final t = range <= 0
              ? 0.0
              : ((constraints.maxHeight - collapsedHeight) / range).clamp(
                  0.0,
                  1.0,
                );

          return Stack(
            fit: StackFit.expand,
            children: [
              // Always laid out at full size and clipped by the shrinking bar,
              // so the map is not re-laid-out on every scroll frame.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: _mapHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      RestaurantLocationMapScreen.open(context, restaurant),
                  child: restaurant.isOpen
                      ? _buildRestaurantMap(context, restaurant)
                      : ColorFiltered(
                          colorFilter: RestaurantClosedStyle.greyscale,
                          child: _buildRestaurantMap(context, restaurant),
                        ),
                ),
              ),
              // Soft scrim so the white status-bar icons and buttons stay
              // readable over a light map.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: topInset + kToolbarHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Fades the map into the red bar as the header collapses.
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: AppColors.primary.withValues(alpha: 1 - t),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: IgnorePointer(
                  ignoring: t < 0.5,
                  child: Opacity(
                    opacity: t,
                    child: _buildLocationCard(context, restaurant),
                  ),
                ),
              ),
              // The name takes the map's place once it has gone.
              Positioned(
                left: 72,
                right: 130,
                top: topInset,
                height: kToolbarHeight,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 1 - t,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        restaurant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// A white round button, legible over both the map and the red bar.
  Widget _circleAction({
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 22,
          color: iconColor ?? const Color(0xFF1E1E1E),
        ),
      ),
    );
  }

  /// A static map centred on the restaurant, with its pin.
  Widget _buildRestaurantMap(BuildContext context, RestaurantModel r) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lat = r.latitude;
    final lng = r.longitude;

    if (lat == null || lng == null) {
      // No coordinates on file for this restaurant: a plain brand wash rather
      // than a map pointing somewhere invented.
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [AppColors.primaryTintDark, AppColors.primaryTintDarkStrong]
                : [AppColors.primaryTint, AppColors.primaryTintStrong],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.location_off_outlined,
            size: 56,
            color: AppColors.primaryAlpha(0.4),
          ),
        ),
      );
    }

    final pins = ref.watch(restaurantMapPinsProvider).value;
    final photoPin = ref
        .watch(restaurantPhotoPinProvider(restaurantPinKey(r)))
        .value;
    final icon = photoPin ?? pins?.restaurant;
    return IgnorePointer(
      child: GoogleMap(
        key: ValueKey('$lat,$lng,${photoPin != null},${icon != null}'),
        liteModeEnabled: true,
        style: MapStyles.mutedGrey,
        initialCameraPosition: CameraPosition(
          target: LatLng(lat, lng),
          zoom: 15.5,
        ),
        markers: {
          if (icon != null)
            Marker(
              markerId: MarkerId(r.id),
              position: LatLng(lat, lng),
              anchor: const Offset(0.5, 1),
              icon: icon,
            ),
        },
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
      ),
    );
  }

  /// The restaurant's address over the bottom of the map, with its rating.
  Widget _buildLocationCard(BuildContext context, RestaurantModel r) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final address = r.area.trim();

    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 10.h, 10.w, 10.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.14),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.primaryTintDark : AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.location_on_rounded,
              color: AppColors.primary,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.restaurantMenuLocation,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : Colors.grey[600],
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  address.isNotEmpty ? address : r.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          // Tap the rating to see ratings & reviews.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showRestaurantReviewsSheet(context, r),
            child: _buildRestaurantRating(r, isDark),
          ),
        ],
      ),
    );
  }

  /// Restaurant rating with its count; "New" until someone has rated it, so a
  /// missing rating never reads as 0 stars.
  Widget _buildRestaurantRating(RestaurantModel r, bool isDark) {
    final rated = r.rating > 0;
    final count = r.reviewCount;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: rated ? const Color(0xFF1FA855) : AppColors.primary,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, color: Colors.white, size: 16.sp),
              SizedBox(width: 3.w),
              Text(
                rated
                    ? r.rating.toStringAsFixed(1)
                    : context.l10n.restaurantMenuNew,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        if (!rated || count > 0) ...[
          SizedBox(height: 3.h),
          Text(
            !rated
                ? context.l10n.reviewsNoRatingsYet
                : context.l10n.reviewsRatingsCount(count),
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.textSecondaryDark : Colors.grey[600],
            ),
          ),
        ],
      ],
    );
  }

  // INFO CARD

  Widget _buildInfoCard(BuildContext context, RestaurantModel restaurant) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 6.h),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (restaurant.isFeatured) ...[
              Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    color: AppColors.primary,
                    size: 14.sp,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    context.l10n.restaurantMenuFeatured,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurant.name,
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E1E1E),
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        // Distance is only shown once it is actually known.
                        [
                          if (restaurant.deliveryTime.isNotEmpty)
                            restaurant.deliveryTime,
                          if (_resolvedDistanceKm(restaurant) case final km?)
                            '${km.toStringAsFixed(1)} km',
                        ].join('  |  '),
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),

            if (!restaurant.isOpen) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: RestaurantClosedStyle.pillColor,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 1.h),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 16.sp,
                        color: const Color(0xFFF87171),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            restaurant.closedLabel,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.restaurantMenuClosedBrowseNote,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFD4D4D8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
            ],

            if (restaurant.offerBadges.isNotEmpty) ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      (constraints.constrainWidth() / 8).floor(),
                      (index) => Container(
                        width: 4,
                        height: 1,
                        color: isDark
                            ? AppColors.borderDark
                            : Colors.grey.shade300,
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  _buildStarburstOfferIcon(),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      restaurant.offerBadges.first,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // PREMIUM STICKY SEARCH BAR

  Widget _buildSearchBar(
    BuildContext context,
    RestaurantModel restaurant,
    RestaurantState state,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vm = ref.read(restaurantViewModelProvider.notifier);

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 2.h, 16.w, 4.h),
      color: isDark ? AppColors.backgroundDark : Colors.white,
      child: Container(
        height: 52.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(28.r),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: 1.2,
          ),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.search_rounded,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              size: 22.sp,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: TextField(
                controller: _searchController,
                textAlignVertical: TextAlignVertical.center,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                onChanged: (val) {
                  vm.setSearchQuery(val);
                },
                onTap: () {
                  Haptics.light();
                },
                style: TextStyle(
                  fontSize: 14.5.sp,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: context.l10n.restaurantMenuSearchHint(
                    restaurant.name,
                  ),
                  hintStyle: TextStyle(
                    fontSize: 13.5.sp,
                    color:
                        (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight)
                            .withValues(alpha: 0.65),
                    fontWeight: FontWeight.w400,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (state.searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  Haptics.light();
                  _searchController.clear();
                  vm.setSearchQuery('');
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w),
                  child: Icon(
                    Icons.close_rounded,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                    size: 20.sp,
                  ),
                ),
              ),
            SizedBox(width: 6.w),
            GestureDetector(
              onTap: () async {
                Haptics.light();
                final query = await VoiceSearchDialog.show(context);
                if (query != null &&
                    query.trim().isNotEmpty &&
                    context.mounted) {
                  developer.log(
                    '[VOICE] Search query passed: "$query"',
                    name: 'VOICE',
                  );
                  developer.log(
                    '[VOICE] Search started for query: "$query"',
                    name: 'VOICE',
                  );
                  _searchController.text = query.trim();
                  vm.setSearchQuery(query.trim());
                }
              },
              child: Container(
                padding: EdgeInsets.all(7.r),
                decoration: BoxDecoration(
                  color: AppColors.primaryTintStrong,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mic_rounded,
                  color: AppColors.primary,
                  size: 20.sp,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SINGLE SEGMENTED FILTER

  Widget _buildSegmentedFilter(BuildContext context, RestaurantState state) {
    final hasVeg = state.allItems.any((f) => f.isVeg);
    final hasNonVeg = state.allItems.any((f) => !f.isVeg);
    if (!hasVeg || !hasNonVeg) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vm = ref.read(restaurantViewModelProvider.notifier);

    int selectedIndex = 0;
    if (state.isVegOnly) {
      selectedIndex = 1;
    } else if (state.isNonVegOnly) {
      selectedIndex = 2;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        // Grows past 40.h only if the label (padding + text) needs it.
        height: math.max(
          40.h,
          8.r + 2 + 4.h + MediaQuery.textScalerOf(context).scale(12.sp * 1.2),
        ),
        padding: EdgeInsets.all(4.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isDark ? AppColors.borderDark : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildSegmentSegment(
                context: context,
                label: context.l10n.filterAll,
                isSelected: selectedIndex == 0,
                icon: null,
                onTap: () {
                  Haptics.light();
                  if (state.isVegOnly) vm.toggleVegOnly();
                  if (state.isNonVegOnly) vm.toggleNonVegOnly();
                },
              ),
            ),
            Expanded(
              child: _buildSegmentSegment(
                context: context,
                label: context.l10n.restaurantMenuVeg,
                isSelected: selectedIndex == 1,
                icon: _buildVegIcon(size: 10),
                onTap: () {
                  Haptics.light();
                  if (state.isNonVegOnly) vm.toggleNonVegOnly();
                  vm.toggleVegOnly();
                },
              ),
            ),
            Expanded(
              child: _buildSegmentSegment(
                context: context,
                label: context.l10n.restaurantMenuNonVeg,
                isSelected: selectedIndex == 2,
                icon: _buildNonVegIcon(size: 10),
                onTap: () {
                  Haptics.light();
                  if (state.isVegOnly) vm.toggleVegOnly();
                  vm.toggleNonVegOnly();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentSegment({
    required BuildContext context,
    required String label,
    required bool isSelected,
    Widget? icon,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.cardDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[icon, SizedBox(width: 4.w)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? _priceGreen
                      : (isDark
                            ? AppColors.textSecondaryDark
                            : Colors.grey[700]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CATEGORY CHIP BAR (jump navigation)

  Widget _buildCategoryChipsBar(BuildContext context, RestaurantState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final seenIds = <String>{};
    final seenNames = <String>{};
    final categories = <RestaurantMenuCategory>[];

    for (final cat in state.categories) {
      final idKey = cat.id.trim();
      final nameKey = cat.name.trim().toLowerCase();

      if (idKey.isNotEmpty && seenIds.contains(idKey)) continue;
      if (nameKey.isNotEmpty && seenNames.contains(nameKey)) continue;

      if (idKey.isNotEmpty) seenIds.add(idKey);
      if (nameKey.isNotEmpty) seenNames.add(nameKey);
      categories.add(cat);
    }

    if (categories.length <= 1) return const SizedBox.shrink();

    return SizedBox(
      // Chip padding + border + one text line, kept inside the pinned bar.
      height: math
          .max(
            40.h,
            16.h + 2 + MediaQuery.textScalerOf(context).scale(13.sp * 1.2),
          )
          .clamp(0.0, _categoryBarHeight),
      child: ListView.separated(
        controller: _chipScrollController,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        itemCount: categories.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isActive = _activeCategoryId == category.id;
          final chipKey = _chipKeys.putIfAbsent(category.id, () => GlobalKey());

          return GestureDetector(
            key: chipKey,
            onTap: () => _onCategoryChipTap(category.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary
                    : (isDark ? AppColors.surfaceDark : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isActive
                      ? AppColors.primary
                      : (isDark ? AppColors.borderDark : Colors.grey.shade300),
                  width: 1,
                ),
              ),
              child: Text(
                category.name,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  color: isActive
                      ? Colors.white
                      : (isDark
                            ? AppColors.textSecondaryDark
                            : Colors.grey[700]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // CATEGORY SECTIONS (jump-to-section menu)

  Widget _buildCategorySections(
    BuildContext context,
    List<RestaurantMenuCategory> categories,
    Map<String, List<FoodModel>> grouped,
    CartState cartState,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sections = categories
        .where((c) => c.id != 'all' && (grouped[c.id]?.isNotEmpty ?? false))
        .toList();

    _lastSectionOrder = sections.map((c) => c.id).toList();

    if (sections.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40.h),
          child: Text(
            context.l10n.restaurantMenuNoDishesMatch,
            style: TextStyle(
              fontSize: 14.sp,
              color: isDark ? AppColors.textSecondaryDark : Colors.grey[600],
            ),
          ),
        ),
      );
    }

    return Column(
      key: _topAnchorKey,
      children: [
        for (final category in sections) ...[
          Padding(
            key: _sectionKeys.putIfAbsent(category.id, () => GlobalKey()),
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  context.l10n.restaurantMenuItemsCount(
                    grouped[category.id]!.length,
                  ),
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : Colors.grey[600],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // "Recommended" mixes categories, so it stays one flat grid.
          if (category.id == RestaurantService.recommendedId)
            _buildDishesGrid(context, grouped[category.id]!, cartState)
          else
            for (final group in RestaurantService.groupBySubCategory(
              grouped[category.id]!,
            ))
              ..._buildSubCategoryGroup(context, category.id, group, cartState),
          SizedBox(height: 24.h),
        ],
      ],
    );
  }

  /// A subcategory's collapsible heading and dishes; just the dishes for those
  /// filed directly under the category.
  List<Widget> _buildSubCategoryGroup(
    BuildContext context,
    String categoryId,
    ({String id, String name, List<FoodModel> items}) group,
    CartState cartState,
  ) {
    if (group.id.isEmpty) {
      return [
        _buildDishesGrid(context, group.items, cartState),
        SizedBox(height: 12.h),
      ];
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final key = '$categoryId/${group.id}';
    // A search result must never sit hidden inside a collapsed group.
    final searching = ref
        .read(restaurantViewModelProvider)
        .searchQuery
        .trim()
        .isNotEmpty;
    final collapsed = !searching && _collapsedSubCategories.contains(key);
    final muted = isDark ? AppColors.textSecondaryDark : Colors.grey[600];
    return [
      Semantics(
        button: true,
        expanded: !collapsed,
        child: InkWell(
          onTap: () => setState(() {
            if (!_collapsedSubCategories.remove(key)) {
              _collapsedSubCategories.add(key);
            }
          }),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                    ),
                  ),
                ),
                Text(
                  '${group.items.length}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
                SizedBox(width: 4.w),
                Icon(
                  collapsed
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_up_rounded,
                  size: 20.sp,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
      if (!collapsed) ...[
        _buildDishesGrid(context, group.items, cartState),
        SizedBox(height: 12.h),
      ],
    ];
  }

  // DISHES GRID WITH FOOD CARD NAVIGATION

  Widget _buildDishesGrid(
    BuildContext context,
    List<FoodModel> dishes,
    CartState cartState,
  ) {
    if (dishes.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40.h),
          child: Text(
            context.l10n.restaurantMenuNoDishesMatch,
            style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
          ),
        ),
      );
    }

    final textScaler = MediaQuery.textScalerOf(context);
    final cardWidth = (MediaQuery.sizeOf(context).width - 32.w - 16.w) / 2;
    final contentHeight =
        140.h +
        8.h +
        math.max(10.sp, 4.h + 2 + textScaler.scale(9.sp * 1.2)) +
        6.h +
        _dishNameHeight(context) +
        8.h +
        12.h +
        2 +
        textScaler.scale(13.sp * 1.2) +
        4;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: dishes.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16.w,
          mainAxisSpacing: 24.h,
          mainAxisExtent: math.max(cardWidth / 0.58, contentHeight),
        ),
        itemBuilder: (context, index) {
          return _buildGridDishCard(context, dishes[index], cartState);
        },
      ),
    );
  }

  Widget _buildGridDishCard(
    BuildContext context,
    FoodModel dish,
    CartState cartState,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quantity = _getQuantity(cartState, dish.id);
    final cartItemId = _getCartItemId(cartState, dish.id);

    return GestureDetector(
      onTap: () {
        Haptics.light();
        final restaurantName =
            (ref.read(restaurantViewModelProvider).restaurant ??
                    widget.restaurant)
                ?.name;
        FoodDetailSheet.show(context, dish, restaurantName: restaurantName);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                key: _dishImageKeys.putIfAbsent(dish.id, () => GlobalKey()),
                height: 140.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.r),
                  color: isDark
                      ? AppColors.surfaceDark
                      : const Color(0xFFF0F0F0),
                ),
                clipBehavior: Clip.antiAlias,
                child: SmartImage(
                  url: dish.imageUrl,
                  category: ImageCategory.food,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              dish.isVeg ? _buildVegIcon(size: 10) : _buildNonVegIcon(size: 10),
              const Spacer(),
              if (dish.rating > 0)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: _priceGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: _priceGreen, size: 9.sp),
                      SizedBox(width: 2.w),
                      Text(
                        dish.reviewCount > 0
                            ? '${dish.rating} (${dish.reviewCount})'
                            : '${dish.rating}',
                        style: TextStyle(
                          fontSize: 9.sp,
                          color: _priceGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          SizedBox(
            height: _dishNameHeight(context),
            child: Text(
              dish.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                height: 1.2,
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: _buildDishPrice(context, dish, isDark)),
              _buildAddButton(context, dish, quantity, cartItemId),
            ],
          ),
        ],
      ),
    );
  }

  /// Selling price; with a menu discount also the struck-out original price and
  /// a green "N% Discount" line under it.
  Widget _buildDishPrice(BuildContext context, FoodModel dish, bool isDark) {
    final priceText = Text(
      '₹${dish.price.toStringAsFixed(0)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13.sp,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
      ),
    );
    final original = dish.originalPrice;
    final percent = dish.discountPercent;
    if (original == null || percent == null || percent <= 0) return priceText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: priceText),
            SizedBox(width: 5.w),
            Flexible(
              child: Text(
                '₹${original.toStringAsFixed(0)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white54 : const Color(0xFF9CA3AF),
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        Text(
          context.l10n.foodPercentDiscount(percent),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w700,
            color: _priceGreen,
          ),
        ),
      ],
    );
  }

  /// Two lines of the dish name at the user's text size (32.h at 1.0).
  double _dishNameHeight(BuildContext context) =>
      math.max(32.h, MediaQuery.textScalerOf(context).scale(13.sp * 1.2) * 2);

  Future<void> _handleFirstAddToCart(FoodModel dish) async {
    Haptics.light();
    await addFoodToCart(context, ref, dish);
  }

  Widget _buildAddButton(
    BuildContext context,
    FoodModel dish,
    int quantity,
    String? cartItemId,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasQty = quantity > 0;
    final closed =
        (ref.read(restaurantViewModelProvider).restaurant ?? widget.restaurant)
            ?.isOpen ==
        false;
    final greyAdd = isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: hasQty ? 6.w : 16.w,
        vertical: hasQty ? 4.h : 6.h,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        border: Border.all(
          color: closed && !hasQty
              ? greyAdd.withValues(alpha: 0.5)
              : _priceGreen.withValues(alpha: hasQty ? 0.4 : 0.3),
        ),
        borderRadius: BorderRadius.circular(8.r),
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
              ? GestureDetector(
                  key: const ValueKey('add'),
                  onTap: () => _handleFirstAddToCart(dish),
                  child: Text(
                    context.l10n.add,
                    style: TextStyle(
                      color: closed ? greyAdd : _priceGreen,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : Row(
                  key: const ValueKey('stepper'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: cartItemId == null
                          ? null
                          : () {
                              Haptics.light();
                              ref
                                  .read(cartViewModelProvider.notifier)
                                  .updateQuantity(cartItemId, quantity - 1);
                            },
                      child: Icon(
                        Icons.remove,
                        color: _priceGreen,
                        size: 14.sp,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      '$quantity',
                      style: TextStyle(
                        color: _priceGreen,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    GestureDetector(
                      onTap: cartItemId == null
                          ? null
                          : () {
                              Haptics.light();
                              ref
                                  .read(cartViewModelProvider.notifier)
                                  .updateQuantity(cartItemId, quantity + 1);
                            },
                      child: Icon(Icons.add, color: _priceGreen, size: 14.sp),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // FLOATING MENU BUTTON & CATEGORY BOTTOM SHEET

  Widget _buildFloatingMenuButton(BuildContext context, RestaurantState state) {
    return GestureDetector(
      onTap: () {
        Haptics.medium();
        _showCategoryBottomSheet(context, state);
      },
      child: Container(
        width: 60.r,
        height: 60.r,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/menuicon.png',
              width: 20.sp,
              height: 20.sp,
              color: Colors.white,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(Icons.restaurant_menu, color: Colors.white, size: 20.sp),
            ),
            SizedBox(height: 2.h),
            Text(
              context.l10n.restaurantMenuButton,
              style: TextStyle(
                color: Colors.white,
                fontSize: 8.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryBottomSheet(BuildContext context, RestaurantState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categories = state.categories;

    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.r),
              topRight: Radius.circular(24.r),
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white30 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      context.l10n.restaurantMenuCategories,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close_rounded,
                      color: isDark ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: categories.length,
                  separatorBuilder: (context, index) => Divider(
                    color: isDark ? AppColors.borderDark : Colors.grey.shade200,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final category = categories[index];

                    return ListTile(
                      contentPadding: EdgeInsets.symmetric(vertical: 4.h),
                      title: Text(
                        category.name,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E1E1E),
                        ),
                      ),
                      trailing: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          '${category.itemCount}',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _onCategoryChipTap(category.id);
                      },
                    );
                  },
                ),
              ),
              SizedBox(height: 10.h),
            ],
          ),
        );
      },
    );
  }

  // SHARED HELPERS

  Widget _buildStarburstOfferIcon() {
    return SizedBox(
      width: 28.sp,
      height: 28.sp,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(28.sp, 28.sp),
            painter: _StarburstPainter(color: AppColors.primary),
          ),
          Text(
            '%',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.sp,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVegIcon({double size = 10}) {
    return Container(
      width: size.sp,
      height: size.sp,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF008A45), width: 1),
        borderRadius: BorderRadius.circular(2.r),
      ),
      alignment: Alignment.center,
      child: Container(
        width: (size * 0.4).sp,
        height: (size * 0.4).sp,
        decoration: const BoxDecoration(
          color: Color(0xFF008A45),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildNonVegIcon({double size = 10}) {
    return Container(
      width: size.sp,
      height: size.sp,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE23744), width: 1),
        borderRadius: BorderRadius.circular(2.r),
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size((size * 0.5).sp, (size * 0.5).sp),
        painter: _TrianglePainter(color: const Color(0xFFE23744)),
      ),
    );
  }
}

// Delegate for Sticky Persistent Search Bar (safely positioned below Status
// Bar)
class _StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double topPadding;

  _StickySearchBarDelegate({required this.child, required this.topPadding});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColors.backgroundDark : Colors.white,
      padding: EdgeInsets.only(top: topPadding),
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  double get maxExtent => 58.h + topPadding;

  @override
  double get minExtent => 58.h + topPadding;

  @override
  bool shouldRebuild(covariant _StickySearchBarDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.topPadding != topPadding;
  }
}

class _StickyCategoryBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double barHeight;

  _StickyCategoryBarDelegate({required this.child, required this.barHeight});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColors.backgroundDark : Colors.white,
      alignment: Alignment.center,
      child: child,
    );
  }

  @override
  double get maxExtent => barHeight;

  @override
  double get minExtent => barHeight;

  @override
  bool shouldRebuild(covariant _StickyCategoryBarDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.barHeight != barHeight;
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarburstPainter extends CustomPainter {
  final Color color;
  _StarburstPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final innerRadius = outerRadius * 0.8;
    const points = 12;

    for (int i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (i * math.pi) / points;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
