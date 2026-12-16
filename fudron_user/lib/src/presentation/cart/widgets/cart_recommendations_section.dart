import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/food_model.dart';
import '../../../domain/model/restaurant_menu_category.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../common_widgets/smart_image.dart';
import '../../home/viewmodels/veg_filter_provider.dart';
import '../../../di/restaurant_providers.dart';
import '../../restaurant/viewmodels/restaurant_detail_viewmodel.dart';
import '../../restaurant/widgets/food_detail_sheet.dart';
import '../animations/add_to_cart_animation.dart';
import '../viewmodels/cart_viewmodel.dart';

class CartRecommendationsSection extends ConsumerStatefulWidget {
  final String restaurantId;
  final GlobalKey? targetCartKey;

  const CartRecommendationsSection({
    super.key,
    required this.restaurantId,
    this.targetCartKey,
  });

  @override
  ConsumerState<CartRecommendationsSection> createState() =>
      _CartRecommendationsSectionState();
}

class _CartRecommendationsSectionState
    extends ConsumerState<CartRecommendationsSection> {
  int _selectedTabIndex = 0;
  final _tabScrollController = ScrollController();
  final _tabKeys = <GlobalKey>[];

  /// Tab id for the always-first Beverages strip (like other food apps' cart
  /// "Add a drink" row).
  static const _beveragesId = '__beverages';

  static final _beverageWords = RegExp(
    r'\b(beverages?|drinks?|juices?|shakes?|milkshakes?|lassi|chaas|chhach|'
    r'buttermilk|coffee|cappuccino|latte|espresso|tea|chai|soda|cola|coke|'
    r'pepsi|sprite|fanta|thums ?up|limca|7 ?up|mojitos?|mocktails?|'
    r'smoothies?|lemonade|nimbu pani|shikanji|coolers?|frappe|'
    r'(mineral )?water|falooda|sharbat|sherbet|fresh lime|lime soda|'
    r'red bull)\b',
    caseSensitive: false,
  );

  static bool _isBeverage(FoodModel f) =>
      _beverageWords.hasMatch(f.categoryName) ||
      _beverageWords.hasMatch(f.subCategoryName) ||
      _beverageWords.hasMatch(f.name);

  void _selectTab(int index) {
    setState(() => _selectedTabIndex = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index >= _tabKeys.length) return;
      final tabContext = _tabKeys[index].currentContext;
      if (tabContext != null) {
        Scrollable.ensureVisible(
          tabContext,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.5,
        );
      }
    });
  }

  void _onUserSelected(int index) {
    Haptics.light();
    _selectTab(index);
  }

  @override
  void dispose() {
    _tabScrollController.dispose();
    super.dispose();
  }

  /// Upsell strip, not a menu: a handful of suggestions is the point, and the
  /// cap is what makes building the row eagerly (for IntrinsicHeight) cheap.
  static const int _maxCards = 12;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;

    final menuAsync = ref.watch(restaurantMenuProvider(widget.restaurantId));
    final isVegOnly = ref.watch(vegFilterProvider);

    return menuAsync.when(
      data: (items) {
        final rawItems = isVegOnly
            ? items.where((f) => f.isVeg).toList()
            : items;
        if (rawItems.isEmpty) return const SizedBox.shrink();

        final service = ref.read(restaurantServiceProvider);
        final beverages = rawItems.where(_isBeverage).toList();
        final categories = <RestaurantMenuCategory>[
          if (beverages.isNotEmpty)
            RestaurantMenuCategory(
              id: _beveragesId,
              name: context.l10n.categoryBeverages,
              itemCount: beverages.length,
            ),
          ...service
              .extractCategories(rawItems)
              .where(
                (c) =>
                    c.id != 'all' &&
                    !(beverages.isNotEmpty && _beverageWords.hasMatch(c.name)),
              ),
        ];
        if (categories.isEmpty) return const SizedBox.shrink();
        final tabIndex = _selectedTabIndex % categories.length;
        while (_tabKeys.length < categories.length) {
          _tabKeys.add(GlobalKey());
        }

        final displayItems = categories[tabIndex].id == _beveragesId
            ? beverages
            : service.filterMenu(
                items: rawItems,
                query: '',
                categoryId: categories[tabIndex].id,
                isVegOnly: isVegOnly,
                isNonVegOnly: false,
                isMinRating4: false,
              );
        if (displayItems.isEmpty) return const SizedBox.shrink();
        final shown = displayItems.take(_maxCards).toList();

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row with circular icon and section title
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A2A)
                          : const Color(0xFFF2F4F7),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.grid_view_rounded,
                      size: 18,
                      color: isDark ? Colors.white70 : const Color(0xFF344054),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.cartCompleteYourMeal,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Category Tabs Row (Scrollable with proper spacing and padding)
              SingleChildScrollView(
                controller: _tabScrollController,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF262626)
                        : const Color(0xFFF2F4F7),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(categories.length, (index) {
                      final isSelected = tabIndex == index;
                      return Padding(
                        key: _tabKeys[index],
                        padding: EdgeInsets.only(
                          right: index == categories.length - 1 ? 0 : 4,
                        ),
                        child: GestureDetector(
                          onTap: () => _onUserSelected(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark
                                        ? const Color(0xFF383838)
                                        : Colors.white)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: isSelected && !isDark
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.06,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? (isDark
                                            ? Colors.white
                                            : const Color(0xFF1D2939))
                                      : (isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondaryLight),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (categories[index].id ==
                                        _beveragesId) ...[
                                      Icon(
                                        Icons.local_drink_rounded,
                                        size: 15,
                                        color: isSelected
                                            ? AppColors.secondary
                                            : (isDark
                                                  ? AppColors.textSecondaryDark
                                                  : AppColors
                                                        .textSecondaryLight),
                                      ),
                                      const SizedBox(width: 5),
                                    ],
                                    Text(categories[index].name, maxLines: 1),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Horizontal Scrollable Products List
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < shown.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        _RecommendationProductCard(
                          // Keyed by item, not position.
                          key: ValueKey(shown[i].id),
                          food: shown[i],
                          targetCartKey: widget.targetCartKey,
                          textColor: textColor,
                          secondaryTextColor: secondaryTextColor,
                          isDark: isDark,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        height: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const SkeletonFoodItemCard(),
      ),
      error: (error, stackTrace) => const SizedBox.shrink(),
    );
  }
}

class _RecommendationProductCard extends ConsumerStatefulWidget {
  final FoodModel food;
  final GlobalKey? targetCartKey;
  final Color textColor;
  final Color secondaryTextColor;
  final bool isDark;

  const _RecommendationProductCard({
    super.key,
    required this.food,
    required this.targetCartKey,
    required this.textColor,
    required this.secondaryTextColor,
    required this.isDark,
  });

  @override
  ConsumerState<_RecommendationProductCard> createState() =>
      _RecommendationProductCardState();
}

class _RecommendationProductCardState
    extends ConsumerState<_RecommendationProductCard> {
  final GlobalKey _imageKey = GlobalKey();

  void _onAddToCart() {
    Haptics.light();
    final targetKey = widget.targetCartKey;
    if (targetKey == null || targetKey.currentContext == null) {
      ref.read(cartViewModelProvider.notifier).addItem(widget.food);
      Haptics.medium();
      return;
    }

    AddToCartAnimation.run(
      context: context,
      startKey: _imageKey,
      endKey: targetKey,
      imageUrl: widget.food.imageUrl,
      onAnimationComplete: () {
        ref.read(cartViewModelProvider.notifier).addItem(widget.food);
        Haptics.medium();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final vegColor = food.isVeg
        ? const Color(0xFF2E8B57)
        : const Color(0xFFB33A3A);

    return GestureDetector(
      onTap: () {
        Haptics.light();
        FoodDetailSheet.show(context, food);
      },
      child: SizedBox(
        width: 125,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Food Image with Veg/Non-Veg badge and floating "+" button
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Image container
                ClipRRect(
                  key: _imageKey,
                  borderRadius: BorderRadius.circular(14),
                  child: SmartImage(
                    url: food.imageUrl,
                    category: ImageCategory.food,
                    width: 125,
                    height: 110,
                    fit: BoxFit.cover,
                  ),
                ),

                // Veg / Non-Veg Indicator at Bottom Left
                Positioned(
                  bottom: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        border: Border.all(color: vegColor, width: 1.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Center(
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: vegColor,
                            shape: food.isVeg
                                ? BoxShape.circle
                                : BoxShape.rectangle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Floating Plus / Add Button at Bottom Right
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    elevation: 2,
                    shadowColor: Colors.black26,
                    child: InkWell(
                      onTap: _onAddToCart,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.add_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // Product Name
            Text(
              food.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: widget.textColor,
                height: 1.15,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 3),

            // Price
            Text(
              '₹${food.price.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: widget.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
