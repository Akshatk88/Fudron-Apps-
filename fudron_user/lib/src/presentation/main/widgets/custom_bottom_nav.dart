import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../generated/l10n/app_localizations.dart';
import '../../../core/utils/haptics.dart';
import '../../branding/app_colors.dart';
import '../../home/widgets/mockup_scale.dart';
import '../../navigation/route_names.dart';

/// One bottom-nav destination: either a tab of the main shell ([branch]) or a
/// full screen opened on top of it ([route]).
class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.branch,
    this.route,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int? branch;
  final String? route;
}

/// Home · Quick Delivery · Orders · Offers · Account.
class CustomBottomNav extends StatelessWidget {
  /// The shell's current branch index (0 = Home, 2 = Quick Delivery, 3 =
  /// Account).
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    final items = [
      _NavItem(
        label: l10n.home,
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        branch: 0,
      ),
      _NavItem(
        label: l10n.store99,
        icon: Icons.bolt_outlined,
        activeIcon: Icons.bolt_rounded,
        branch: 2,
      ),
      _NavItem(
        label: l10n.orders,
        icon: Icons.shopping_bag_outlined,
        activeIcon: Icons.shopping_bag_rounded,
        route: RouteNames.orders,
      ),
      _NavItem(
        label: l10n.navOffers,
        icon: Icons.local_offer_outlined,
        activeIcon: Icons.local_offer_rounded,
        route: RouteNames.allOffers,
      ),
      _NavItem(
        label: l10n.navAccount,
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        branch: 3,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : const Color(0xFFEDEDED),
          ),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12.mk,
                  offset: Offset(0, -3.mk),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(6.mk, 18.mk, 6.mk, 14.mk),
          child: Row(
            children: [
              for (final item in items)
                Expanded(
                  child: _buildItem(
                    context,
                    item,
                    isSelected:
                        item.branch != null && item.branch == currentIndex,
                    isDark: isDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    _NavItem item, {
    required bool isSelected,
    required bool isDark,
  }) {
    final color = isSelected
        ? AppColors.primary
        : (isDark ? AppColors.textSecondaryDark : const Color(0xFF6B7280));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.light();
        final route = item.route;
        if (route != null) {
          context.push(route);
        } else {
          onTap(item.branch!);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? item.activeIcon : item.icon,
            color: color,
            size: 44.mk,
          ),
          SizedBox(height: 8.mk),
          // Shrinks a long label ("Quick Delivery") to fit its fifth of the bar
          // instead of cutting it off.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 21.mkSp,
                height: 1.2,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
