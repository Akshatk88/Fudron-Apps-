import 'package:flutter/material.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/category_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/smart_image.dart';
import 'mockup_scale.dart';

/// Horizontal row of rounded-square category tiles.
class CategoryList extends StatelessWidget {
  /// How many tiles are visible at once (including "All").
  static const _visible = 5;

  final List<CategoryModel> categories;
  final ValueChanged<String>? onCategorySelected;
  final String selectedCategoryName;

  const CategoryList({
    super.key,
    required this.categories,
    this.onCategorySelected,
    this.selectedCategoryName = 'All',
  });

  /// Backend names arrive in whatever case the admin typed ("south indian");
  /// the row reads as a set only when they are shown consistently.
  static String _titleCase(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final seenIds = <String>{};
    final seenNames = <String>{};
    final uniqueCategories = <CategoryModel>[];

    for (final c in categories) {
      final idKey = c.id.trim();
      final nameKey = c.name.trim().toLowerCase();

      final isDuplicateId = idKey.isNotEmpty && seenIds.contains(idKey);
      final isDuplicateName = nameKey.isNotEmpty && seenNames.contains(nameKey);

      if (isDuplicateId || isDuplicateName) continue;

      if (idKey.isNotEmpty) seenIds.add(idKey);
      if (nameKey.isNotEmpty) seenNames.add(nameKey);
      uniqueCategories.add(c);
    }

    final items = <CategoryModel?>[null, ...uniqueCategories]; // null = "All"

    // Exactly [_visible] tiles fill the row; the rest scroll in.
    final tileMk = columnWidthMk(_visible, pad: 17, gap: 12);
    final k = tileMk / 104;

    return SizedBox(
      height:
          (110.mk * k) +
          12.mk +
          MediaQuery.textScalerOf(context).scale(16.5.mkSp * 1.2) +
          8.mk +
          5.mk +
          6.mk,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 17.mk),
        itemCount: items.length,
        separatorBuilder: (context, index) => SizedBox(width: 12.mk),
        itemBuilder: (context, index) {
          final cat = items[index];
          final name = _titleCase(cat?.name ?? 'All');
          final isAll = cat == null;
          final isSelected =
              selectedCategoryName.toLowerCase() == name.toLowerCase();
          final tileWidth = tileMk.mk;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.light();
              onCategorySelected?.call(cat?.name ?? 'All');
            },
            child: SizedBox(
              width: tileWidth,
              child: Column(
                children: [
                  isAll
                      ? _AllTile(width: tileWidth, scale: k)
                      : _PhotoTile(
                          width: tileWidth,
                          scale: k,
                          name: name,
                          imageUrl: cat.imageUrl,
                          isDark: isDark,
                        ),
                  SizedBox(height: 12.mk),
                  Text(
                    isAll ? context.l10n.filterAll : name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight),
                      fontSize: 16.5.mkSp,
                      height: 1.2,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8.mk),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: isSelected ? 34.mk : 0,
                    height: 5.mk,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2.mk),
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

/// The red "All" tile: a diagonal gradient of the theme red, a soft red glow
/// beneath, and a white 2×2 glyph of rounded squares.
class _AllTile extends StatelessWidget {
  const _AllTile({required this.width, required this.scale});

  final double width;
  final double scale;

  @override
  Widget build(BuildContext context) {
    Widget square() => Container(
      width: 17.mk * scale,
      height: 17.mk * scale,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6.mk * scale),
      ),
    );

    return Container(
      width: width,
      height: 110.mk * scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28.mk * scale),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.primary, Colors.white, 0.06)!,
            Color.lerp(AppColors.primary, Colors.black, 0.14)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryAlpha(0.32),
            blurRadius: 16.mk * scale,
            offset: Offset(0, 7.mk * scale),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                square(),
                SizedBox(width: 5.mk * scale),
                square(),
              ],
            ),
            SizedBox(height: 5.mk * scale),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                square(),
                SizedBox(width: 5.mk * scale),
                square(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A category photo filling a rounded tile inside a thin white ring.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.width,
    required this.scale,
    required this.name,
    required this.imageUrl,
    required this.isDark,
  });

  final double width;
  final double scale;
  final String name;
  final String imageUrl;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24.mk * scale);
    return Container(
      width: width,
      height: 110.mk * scale,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.20),
            blurRadius: 16.mk * scale,
            offset: Offset(0, 7.mk * scale),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: SmartImage(
          url: imageUrl,
          category: ImageCategory.category,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          // The admin may not have uploaded a photo, or the CDN may refuse it.
          fallback: (context) => _InitialFallback(name: name, isDark: isDark),
        ),
      ),
    );
  }
}

class _InitialFallback extends StatelessWidget {
  const _InitialFallback({required this.name, required this.isDark});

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
