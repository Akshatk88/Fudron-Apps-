import '../common_widgets/app_refresh_indicator.dart';
import '../common_widgets/skeleton_loading.dart';
import '../common_widgets/exit_confirmation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/localizations.dart';
import '../branding/app_colors.dart';
import '../cart/widgets/floating_view_cart_bar.dart';
import '../navigation/route_names.dart';
import '../../data/models/category_model.dart';
import '../../data/models/promo_banner_model.dart';
import '../../data/models/restaurant_model.dart';
import '../../data/models/food_model.dart';
import '../orders/viewmodels/active_order_viewmodel.dart';
import 'screens/home_filter_screen.dart';
import 'viewmodels/banners_viewmodel.dart';
import '../../../generated/l10n/app_localizations.dart';
import '../location/live_location_viewmodel.dart';
import 'viewmodels/home_viewmodel.dart';
import 'viewmodels/veg_filter_provider.dart';
import 'viewmodels/zone_menu_categories_provider.dart';
import 'widgets/advertisement_section.dart';
import 'widgets/category_list.dart';
import 'widgets/home_header_banner.dart';
import 'widgets/map_preview_card.dart';
import 'widgets/mockup_scale.dart';
import 'widgets/nearby_restaurants_list.dart';
import 'widgets/popular_cuisines_list.dart';
import 'widgets/promo_banner_carousel.dart';
import 'widgets/popular_items_list.dart';
import 'widgets/restaurant_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final GlobalKey<FloatingViewCartBarState> _cartBarKey =
      GlobalKey<FloatingViewCartBarState>();
  final ScrollController _scrollController = ScrollController();
  String _selectedCategory = 'All';
  bool _headerScrolledAway = false;

  double get _headerGap => 12.mk;
  double get _sectionGap => 20.mk;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(activeOrderViewModelProvider.notifier).fetchActiveOrder();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Back from the system settings (or a prompt): if location was unresolved,
  /// try again so the header updates without the user doing anything.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final status = ref.read(liveLocationProvider).status;
    if (status != LiveLocationStatus.ready &&
        status != LiveLocationStatus.loading) {
      ref.read(liveLocationProvider.notifier).refresh();
    }
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final away = _scrollController.offset > 110.h;
    if (away != _headerScrolledAway) {
      setState(() => _headerScrolledAway = away);
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeViewModelProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit == true) {
          SystemNavigator.pop();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_headerScrolledAway && !isDark)
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: isDark
              ? AppColors.backgroundDark
              : AppColors.backgroundLight,
          body: SafeArea(
            top: false,
            child: Stack(
              children: [
                AppRefreshIndicator(
                  onRefresh: () async {
                    await ref
                        .read(homeViewModelProvider.notifier)
                        .loadHomeData(isRefresh: true);
                    await ref
                        .read(activeOrderViewModelProvider.notifier)
                        .fetchActiveOrder(isRefresh: true);
                    ref.invalidate(promoBannersProvider);
                    ref.invalidate(heroBannersProvider);
                    ref.invalidate(advertisementsProvider);
                  },
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // 1.
                      SliverToBoxAdapter(
                        child: HomeHeader(
                          bottom: CategoryList(
                            categories: _availableCategories(homeState),
                            selectedCategoryName: _selectedCategory,
                            onCategorySelected: (catName) {
                              setState(() => _selectedCategory = catName);
                            },
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 8.mk),

                            // 2.
                            MapPreviewCard(
                              restaurants:
                                  homeState.nearbyRestaurants.asData?.value ??
                                  const [],
                            ),

                            SizedBox(height: 13.mk),

                            // 3.
                            _buildBannerCarousel(),

                            // 3b.
                            _buildAdvertisements(),

                            // 4.
                            _buildSectionHeader(
                              title: context.l10n.homeTopRestaurants,
                              onViewAll: () => _openFilter(
                                title: context.l10n.homeTopRestaurants,
                                emptyMessage:
                                    context.l10n.homeNoRestaurantsNearbyNow,
                                emptyIcon: Icons.storefront_rounded,
                                matches: (r) => true,
                              ),
                              isDark: isDark,
                            ),
                            SizedBox(height: _headerGap),
                            homeState.nearbyRestaurants.when(
                              data: (restaurants) => NearbyRestaurantsList(
                                restaurants: _filterRestaurants(restaurants),
                              ),
                              loading: () => const SkeletonBanner(height: 190),
                              error: (err, stack) => const SizedBox.shrink(),
                            ),

                            SizedBox(height: 10.mk),

                            // 5.
                            ..._buildPopularCuisines(
                              homeState.nearbyRestaurants.asData?.value ??
                                  const [],
                              isDark,
                            ),

                            // 6. 99 Store.
                            homeState.popularFoods.when(
                              data: (foods) => PopularItemsList(
                                foods: _filterFoods(
                                  foods,
                                  ref.watch(vegFilterProvider),
                                ),
                                restaurants:
                                    homeState.nearbyRestaurants.asData?.value ??
                                    const [],
                                cartBarKey: _cartBarKey,
                                onAddToCartAnimationComplete: () {
                                  _cartBarKey.currentState?.bump();
                                },
                              ),
                              loading: () => const SkeletonBanner(height: 140),
                              error: (err, stack) => const SizedBox.shrink(),
                            ),

                            SizedBox(height: _sectionGap),

                            // 7.
                            homeState.nearbyRestaurants.when(
                              data: (allRestaurants) {
                                final restaurants = _filterRestaurants(
                                  allRestaurants,
                                );
                                if (restaurants.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildSectionHeader(
                                      title: l10n.restaurantsDeliveringToYou(
                                        restaurants.length,
                                      ),
                                      onViewAll: null,
                                      isDark: isDark,
                                    ),
                                    SizedBox(height: _headerGap),
                                    ListView.builder(
                                      padding: EdgeInsets.zero,
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: restaurants.length,
                                      itemBuilder: (context, index) {
                                        return RestaurantCard(
                                          restaurant: restaurants[index],
                                          index: index,
                                        );
                                      },
                                    ),
                                  ],
                                );
                              },
                              loading: () =>
                                  const SkeletonRestaurantList(count: 3),
                              error: (err, stack) => const SizedBox.shrink(),
                            ),

                            SizedBox(height: 100.h),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Floating View Cart Bar
                FloatingViewCartBar(
                  key: _cartBarKey,
                  onTap: () {
                    Haptics.light();
                    context.go(RouteNames.cart);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBannerCarousel() {
    final promos = ref.watch(promoBannersProvider).value ?? const [];
    final heroes = ref.watch(heroBannersProvider).value ?? const <String>[];
    final banners = promos.isNotEmpty
        ? promos
        : [
            for (final url in heroes)
              if (url.isNotEmpty) PromoBannerModel(id: url, imageUrl: url),
          ];
    if (banners.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PromoBannerCarousel(banners: banners),
        SizedBox(height: 12.mk),
      ],
    );
  }

  /// Restaurant ads for the user's zone; collapses when there are none.
  Widget _buildAdvertisements() {
    final ads = ref.watch(advertisementsProvider).value ?? const [];
    if (ads.isEmpty) return const SizedBox.shrink();
    return AdvertisementSection(ads: ads);
  }

  List<Widget> _buildPopularCuisines(
    List<RestaurantModel> restaurants,
    bool isDark,
  ) {
    if (restaurants.every((r) => r.tags.isEmpty)) return const [];
    void openCuisine(String cuisine) => _openFilter(
      title: cuisine,
      emptyMessage: context.l10n.homeNoCuisineRestaurantsNearby(cuisine),
      emptyIcon: Icons.restaurant_menu_rounded,
      matches: (r) =>
          r.tags.any((t) => t.trim().toLowerCase() == cuisine.toLowerCase()),
    );
    return [
      _buildSectionHeader(
        title: context.l10n.homePopularCuisines,
        onViewAll: () => _openFilter(
          title: context.l10n.homeAllCuisines,
          emptyMessage: context.l10n.homeNoRestaurantsNearbyNow,
          emptyIcon: Icons.restaurant_menu_rounded,
          matches: (r) => r.tags.isNotEmpty,
        ),
        isDark: isDark,
      ),
      SizedBox(height: _headerGap),
      PopularCuisinesList(restaurants: restaurants, onSelected: openCuisine),
      SizedBox(height: _sectionGap),
    ];
  }

  void _openFilter({
    required String title,
    required String emptyMessage,
    required IconData emptyIcon,
    required bool Function(RestaurantModel) matches,
  }) {
    Haptics.light();
    context.push(
      RouteNames.homeFilter,
      extra: HomeFilterArgs(
        title: title,
        emptyMessage: emptyMessage,
        emptyIcon: emptyIcon,
        matches: matches,
      ),
    );
  }

  /// Section Header (Title + grey "View All >")
  Widget _buildSectionHeader({
    required String title,
    required VoidCallback? onViewAll,
    required bool isDark,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.mk),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 21.mkSp,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
          ),
          if (onViewAll != null)
            InkWell(
              onTap: () {
                Haptics.light();
                onViewAll();
              },
              child: Row(
                children: [
                  Text(
                    AppLocalizations.of(context)!.viewAll,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textPrimaryLight,
                      fontSize: 18.mkSp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textPrimaryLight,
                    size: 22.mk,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  bool get _hasCategorySelected =>
      _selectedCategory != 'All' && _selectedCategory != 'More';

  /// The category behind the selected chip (chips carry the name).
  CategoryModel? _selectedCategoryModel(HomeState s) {
    if (!_hasCategorySelected) return null;
    final key = _selectedCategory.trim().toLowerCase();
    for (final c in s.categories.asData?.value ?? const <CategoryModel>[]) {
      if (c.name.trim().toLowerCase() == key) return c;
    }
    return null;
  }

  /// Which nearby restaurants serve which category, from their menus.
  ZoneMenuCategories? _zoneIndex(HomeState s) {
    final restaurants = s.nearbyRestaurants.asData?.value;
    if (restaurants == null) return null;
    return ref
        .watch(zoneMenuCategoriesProvider(zoneMenuCategoriesKey(restaurants)))
        .asData
        ?.value;
  }

  /// Dishes filed under the selected category, by the category the restaurant
  /// gave them.
  List<FoodModel> _filterFoods(List<FoodModel> foods, bool isVegOnly) {
    var result = foods;
    final selected = _selectedCategoryModel(ref.read(homeViewModelProvider));
    if (_hasCategorySelected) {
      final id = selected?.id.trim() ?? '';
      final name = _selectedCategory.trim().toLowerCase();
      result = result
          .where(
            (f) =>
                (id.isNotEmpty && selected!.matchesId(f.categoryId)) ||
                f.categoryName.trim().toLowerCase() == name,
          )
          .toList();
    }
    if (isVegOnly) {
      result = result.where((f) => f.isVeg).toList();
    }
    return result;
  }

  /// With a category selected: exactly the restaurants whose menu has an
  /// available dish in it.
  List<RestaurantModel> _filterRestaurants(List<RestaurantModel> restaurants) {
    final isVegOnly = ref.watch(vegFilterProvider);
    var list = restaurants;
    if (isVegOnly) {
      list = list.where((r) => r.isPureVeg).toList();
    }
    if (!_hasCategorySelected) return list;

    final home = ref.read(homeViewModelProvider);
    final selected = _selectedCategoryModel(home);
    final index = _zoneIndex(home);
    if (selected == null || index == null) return const [];
    final serving = index.restaurantsFor(selected);
    return list.where((r) => serving.contains(r.id)).toList();
  }

  /// The backend's categories, minus any no nearby restaurant serves: a chip is
  /// shown only when tapping it would list at least one restaurant.
  List<CategoryModel> _availableCategories(HomeState s) {
    final categories = s.categories.asData?.value;
    final index = _zoneIndex(s);
    if (categories == null || index == null) return const [];

    final available = categories.where(index.serves).toList();

    if (_hasCategorySelected &&
        !available.any(
          (c) => c.name.toLowerCase() == _selectedCategory.toLowerCase(),
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedCategory = 'All');
      });
    }
    return available;
  }
}
