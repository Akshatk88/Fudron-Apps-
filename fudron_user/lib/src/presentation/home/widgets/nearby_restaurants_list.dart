import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/restaurant_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/smart_image.dart';
import '../../common_widgets/restaurant_closed_overlay.dart';
import '../../favorites/viewmodels/favorites_viewmodel.dart';
import '../../navigation/route_names.dart';
import '../../restaurant/widgets/restaurant_reviews_sheet.dart';
import '../viewmodels/veg_filter_provider.dart';
import 'mockup_scale.dart';

/// Scales a mockup measurement by the card's size relative to the mockup card.
extension _CardScale on num {
  double mkx(double s) => (this * s).mk;
  double spx(double s) => (this * s * 0.80).mkSp;
}

class NearbyRestaurantsList extends ConsumerWidget {
  /// How many cards are visible at once.
  static const _visible = 2.5;

  final List<RestaurantModel> restaurants;

  const NearbyRestaurantsList({super.key, required this.restaurants});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isVegOnly = ref.watch(vegFilterProvider);
    final displayList = isVegOnly
        ? restaurants.where((r) => r.isPureVeg).toList()
        : restaurants;

    if (displayList.isEmpty) return const SizedBox.shrink();
    final favoriteIds =
        ref.watch(favoritesViewModelProvider).value?.restaurantIds ??
        const <String>{};

    // Exactly [_visible] cards fill the row; the rest scroll in.
    final cardMk = (720 - 18 - (_visible.ceil() - 1) * 12) / _visible;
    final scale = cardMk / 173;

    final textLines =
        (15.spx(scale) + 12.spx(scale) + 13.spx(scale) + 13.spx(scale)) * 1.2;
    final cardH =
        (200 * scale).mk +
        MediaQuery.textScalerOf(context).scale(textLines) -
        textLines;

    Widget cardAt(int i) {
      final r = displayList[i];
      return SizedBox(
        height: cardH,
        child: _TopRestaurantCard(
          restaurant: r,
          width: cardMk,
          scale: scale,
          isFavorite: favoriteIds.contains(r.id),
          onToggleFavorite: () {
            Haptics.light();
            ref.read(favoritesViewModelProvider.notifier).toggle(r.id, r);
          },
        ),
      );
    }

    return SizedBox(
      height: cardH + 16.mk,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(18.mk, 2.mk, 18.mk, 12.mk),
        itemCount: displayList.length,
        separatorBuilder: (context, index) => SizedBox(width: 12.mk),
        itemBuilder: (context, index) => cardAt(index),
      ),
    );
  }
}

class _TopRestaurantCard extends StatelessWidget {
  const _TopRestaurantCard({
    required this.restaurant,
    required this.width,
    required this.scale,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final RestaurantModel restaurant;
  final double width;
  final double scale;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  /// One chip per card, from the first real attribute the backend gave us.
  ({String label, IconData icon})? _highlight(BuildContext context) {
    final r = restaurant;
    if (r.isPureVeg) {
      return (label: context.l10n.pillPureVeg, icon: Icons.eco_rounded);
    }
    if (r.isFreeDelivery) {
      return (
        label: context.l10n.homeFreeDelivery,
        icon: Icons.delivery_dining_rounded,
      );
    }
    if (r.deliveryFee > 0) {
      return (
        label: context.l10n.homeDeliveryFeeLower(
          r.deliveryFee.toStringAsFixed(0),
        ),
        icon: Icons.delivery_dining_rounded,
      );
    }
    if (r.area.isNotEmpty) {
      return (label: r.area, icon: Icons.location_on_rounded);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlight = _highlight(context);
    final photoUrl = r.coverImages.isNotEmpty
        ? r.coverImages.first
        : r.imageUrl;

    return GestureDetector(
      onTap: () {
        Haptics.light();
        context.push(RouteNames.restaurantDetail, extra: r);
      },
      child: Container(
        width: width.mk,
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(10.mkx(scale)),
          border: isDark ? Border.all(color: AppColors.borderDark) : null,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.09),
                    blurRadius: 12.mkx(scale),
                    offset: Offset(0, 4.mkx(scale)),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClosedImage.forRestaurant(
                  restaurant: r,
                  child: SmartImage(
                    url: photoUrl,
                    category: ImageCategory.restaurant,
                    height: 86.mkx(scale),
                    width: width.mk,
                    fit: BoxFit.cover,
                    fallback: (context) =>
                        _PhotoFallback(isDark: isDark, scale: scale),
                  ),
                ),
                Positioned(
                  top: 7.mkx(scale),
                  right: 8.mkx(scale),
                  child: GestureDetector(
                    onTap: onToggleFavorite,
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? AppColors.primary : Colors.white,
                      size: 25.mkx(scale),
                      shadows: const [
                        Shadow(color: Colors.black45, blurRadius: 6),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: -14.mkx(scale),
                  left: 8.mkx(scale),
                  child: Container(
                    width: 28.mkx(scale),
                    height: 28.mkx(scale),
                    padding: EdgeInsets.all(1.5.mkx(scale)),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black26, blurRadius: 4),
                      ],
                    ),
                    child: ClipOval(
                      child: SmartImage(
                        url: r.imageUrl,
                        category: ImageCategory.brand,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        fallback: (context) =>
                            _LogoFallback(name: r.name, scale: scale),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                10.mkx(scale),
                10.mkx(scale),
                8.mkx(scale),
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.spx(scale),
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: RestaurantClosedStyle.nameColor(
                        r.isOpen,
                        isDark,
                        isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                  if (r.tags.isNotEmpty)
                    Text(
                      r.tags.take(2).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.spx(scale),
                        height: 1.2,
                        color: const Color(0xFFB4B9C0),
                      ),
                    ),
                  SizedBox(height: 3.mkx(scale)),
                  Row(
                    children: [
                      ...[
                        GestureDetector(
                          // Rated: the badge opens reviews; "New" falls through
                          // to the card and opens the restaurant.
                          behavior: HitTestBehavior.opaque,
                          onTap: r.rating > 0
                              ? () => showRestaurantReviewsSheet(context, r)
                              : null,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.mkx(scale),
                              vertical: 1.5.mkx(scale),
                            ),
                            decoration: BoxDecoration(
                              color: r.rating > 0 && r.isOpen
                                  ? AppColors.success
                                  : AppColors.neutral600,
                              borderRadius: BorderRadius.circular(4.mkx(scale)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  color: Colors.white,
                                  size: 13.mkx(scale),
                                ),
                                SizedBox(width: 2.mkx(scale)),
                                Text(
                                  r.rating > 0
                                      ? r.rating.toStringAsFixed(1)
                                      : context.l10n.homeNewBadge,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.spx(scale),
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 14.mkx(scale)),
                      ],
                      if (!r.isOpen)
                        Flexible(
                          child: Text(
                            RestaurantClosedStyle.opensAtText(r).isNotEmpty
                                ? RestaurantClosedStyle.opensAtText(r)
                                : context.l10n.homeClosedNow,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.spx(scale),
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: RestaurantClosedStyle.mutedName(isDark),
                            ),
                          ),
                        )
                      else if (r.deliveryTime.isNotEmpty) ...[
                        Icon(
                          Icons.pedal_bike_rounded,
                          size: 17.mkx(scale),
                          color: AppColors.neutral600,
                        ),
                        SizedBox(width: 5.mkx(scale)),
                        Flexible(
                          child: Text(
                            r.deliveryTime,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.spx(scale),
                              height: 1.2,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.neutral600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (highlight != null && r.isOpen) ...[
                    SizedBox(height: 7.mkx(scale)),
                    _HighlightChip(
                      label: highlight.label,
                      icon: highlight.icon,
                      scale: scale,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft brand wash used when a restaurant has no photo or the CDN refuses it.
class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({required this.isDark, required this.scale});

  final bool isDark;
  final double scale;

  @override
  Widget build(BuildContext context) {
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
          Icons.restaurant_rounded,
          size: 34.mkx(scale),
          color: AppColors.primaryAlpha(0.32),
        ),
      ),
    );
  }
}

/// Initial of the restaurant's name, shown in the logo badge when its logo is
/// missing.
class _LogoFallback extends StatelessWidget {
  const _LogoFallback({required this.name, required this.scale});

  final String name;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primaryTintStrong,
      child: Center(
        child: Text(
          name.trim().isEmpty
              ? '•'
              : String.fromCharCode(name.trim().runes.first).toUpperCase(),
          style: TextStyle(
            fontSize: 13.spx(scale),
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _HighlightChip extends StatelessWidget {
  const _HighlightChip({
    required this.label,
    required this.icon,
    required this.scale,
  });

  final String label;
  final IconData icon;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: BoxConstraints(minHeight: 24.mkx(scale)),
      padding: EdgeInsets.fromLTRB(8.mkx(scale), 0, 12.mkx(scale), 0),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.successDeep.withValues(alpha: 0.25)
            : AppColors.successSoft,
        borderRadius: BorderRadius.circular(6.mkx(scale)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17.mkx(scale), color: AppColors.success),
          SizedBox(width: 9.mkx(scale)),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.spx(scale),
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.neutral700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
