import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../branding/app_colors.dart';
import '../../../di/catalog_providers.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../navigation/route_names.dart';
import 'restaurant_screen.dart';
import '../../../core/utils/localizations.dart';

/// Resolves a restaurant from an id and shows its page.
class RestaurantDetailLoaderScreen extends ConsumerWidget {
  final String restaurantId;

  const RestaurantDetailLoaderScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (restaurantId.isEmpty) {
      return _buildErrorState(
        context,
        isDark,
        context.l10n.restaurantInvalidLink,
      );
    }

    final restaurantAsync = ref.watch(restaurantByIdProvider(restaurantId));

    return restaurantAsync.when(
      loading: () => Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : const Color(0xFFFAFAFA),
        body: const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonRestaurantList(count: 3),
          ),
        ),
      ),
      error: (err, stack) => _buildErrorState(
        context,
        isDark,
        context.l10n.restaurantUnableToLoad,
      ),
      data: (restaurant) {
        if (restaurant == null) {
          return _buildErrorState(
            context,
            isDark,
            context.l10n.restaurantUnavailable,
          );
        }
        return RestaurantScreen(restaurant: restaurant);
      },
    );
  }

  Widget _buildErrorState(BuildContext context, bool isDark, String message) {
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.home);
            }
          },
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n.restaurantNotFound,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: secondaryTextColor),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () => context.go(RouteNames.home),
                icon: const Icon(Icons.home_rounded, size: 18),
                label: Text(
                  context.l10n.restaurantGoToHome,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
