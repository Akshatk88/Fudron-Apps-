import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/restaurant_model.dart';
import '../../branding/app_colors.dart';
import '../viewmodels/cuisine_dishes_provider.dart';
import 'mockup_scale.dart';

/// Rounded-square cuisine tiles.
class PopularCuisinesList extends ConsumerWidget {
  /// How many tiles are visible at once.
  static const _visible = 5;

  const PopularCuisinesList({
    super.key,
    required this.restaurants,
    required this.onSelected,
  });

  final List<RestaurantModel> restaurants;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuisines = topCuisines(restaurants);
    if (cuisines.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dishImages =
        ref.watch(cuisineDishImagesProvider).value ??
        const <String, List<String>>{};

    // Exactly [_visible] tiles fill the row; the rest scroll in.
    final tileMk = columnWidthMk(_visible, pad: 18, gap: 12);
    final k = tileMk / 102;

    return SizedBox(
      height:
          (105.mk * k) +
          12.mk +
          MediaQuery.textScalerOf(context).scale(17.mkSp * 1.2) +
          10.mk,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 18.mk),
        itemCount: cuisines.length,
        separatorBuilder: (context, index) => SizedBox(width: 12.mk),
        itemBuilder: (context, index) {
          final c = cuisines[index];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.light();
              onSelected(c.name);
            },
            child: SizedBox(
              width: tileMk.mk,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular((14 * k).mk),
                    child: SizedBox(
                      width: tileMk.mk,
                      height: (105 * k).mk,
                      child: _DishPhoto(
                        urls: dishImages[c.name.toLowerCase()] ?? const [],
                        name: c.name,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.mk),
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17.mkSp,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shows the first of [urls] that loads.
class _DishPhoto extends StatefulWidget {
  const _DishPhoto({
    required this.urls,
    required this.name,
    required this.isDark,
  });

  final List<String> urls;
  final String name;
  final bool isDark;

  @override
  State<_DishPhoto> createState() => _DishPhotoState();
}

class _DishPhotoState extends State<_DishPhoto> {
  int _index = 0;

  @override
  void didUpdateWidget(_DishPhoto old) {
    super.didUpdateWidget(old);
    if (old.urls.join('|') != widget.urls.join('|')) _index = 0;
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.urls.length) {
      return _InitialTile(name: widget.name, isDark: widget.isDark);
    }
    final failing = _index;
    return CachedNetworkImage(
      imageUrl: widget.urls[_index],
      fit: BoxFit.cover,
      memCacheWidth: 360,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (context, url) =>
          _InitialTile(name: widget.name, isDark: widget.isDark),
      errorWidget: (context, url, error) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _index == failing) {
            setState(() => _index = failing + 1);
          }
        });
        return _InitialTile(name: widget.name, isDark: widget.isDark);
      },
    );
  }
}

class _InitialTile extends StatelessWidget {
  const _InitialTile({required this.name, required this.isDark});

  final String name;
  final bool isDark;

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
        child: Text(
          name.isEmpty
              ? '•'
              : String.fromCharCode(name.runes.first).toUpperCase(),
          style: TextStyle(
            fontSize: 54.mkSp,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryAlpha(0.55),
          ),
        ),
      ),
    );
  }
}
