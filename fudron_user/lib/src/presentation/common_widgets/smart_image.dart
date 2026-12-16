import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/config/api_config.dart';
import '../branding/app_colors.dart';

enum ImageCategory { restaurant, food, category, brand }

class SmartImage extends StatelessWidget {
  final String url;
  final ImageCategory category;
  final BoxFit fit;
  final double? width;
  final double? height;

  final WidgetBuilder? fallback;

  const SmartImage({
    super.key,
    required this.url,
    required this.category,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallback,
  });

  Widget _missing(BuildContext context) =>
      fallback?.call(context) ?? _placeholder(context);

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return _missing(context);
    }

    final dpr = MediaQuery.of(context).devicePixelRatio;
    final hasFiniteWidth = width != null && width!.isFinite;
    final cacheWidth = hasFiniteWidth ? (width! * dpr).round() : null;

    // Uploads are now stored on the API server and come back as relative
    // `/uploads/...` paths.
    final isUploadPath =
        url.startsWith('/uploads/') || url.startsWith('uploads/');
    if (url.startsWith('http') || isUploadPath) {
      final networkUrl = isUploadPath ? ApiConfig.resolveMedia(url) : url;
      return CachedNetworkImage(
        imageUrl: networkUrl,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: cacheWidth,
        fadeInDuration: const Duration(milliseconds: 200),
        fadeOutDuration: const Duration(milliseconds: 100),
        placeholder: (context, url) => _skeleton(context),
        errorWidget: (context, url, error) => _missing(context),
      );
    }

    return Image.asset(
      url,
      fit: fit,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: child,
        );
      },
      errorBuilder: (context, error, stackTrace) => _missing(context),
    );
  }

  /// Brand wash used while an image loads and when it fails.
  static LinearGradient _wash(bool isDark, {bool strong = false}) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [AppColors.primaryTintDark, AppColors.accentTintDark]
          : strong
          ? [AppColors.primaryTintStrong, AppColors.accentTintStrong]
          : [AppColors.primaryTint, AppColors.accentTint],
    );
  }

  Widget _skeleton(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(gradient: _wash(isDark)),
    );
  }

  Widget _placeholder([BuildContext? context]) {
    final isDark =
        context != null && Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(gradient: _wash(isDark, strong: true)),
      alignment: Alignment.center,
      child: Icon(
        category == ImageCategory.food
            ? Icons.restaurant_rounded
            : Icons.storefront_rounded,
        color: isDark ? AppColors.accentLight : AppColors.accentDeep,
        size: (width != null && width! < 40) ? width! * 0.6 : 28,
      ),
    );
  }
}
