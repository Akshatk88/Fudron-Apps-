import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/back_navigation.dart';

import '../../../core/utils/localizations.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../chat/viewmodels/chat_viewmodel.dart';
import '../../navigation/route_names.dart';
import '../utils/order_status_text.dart';

class OrderDetailsHeader extends StatelessWidget
    implements PreferredSizeWidget {
  final OrderModel order;
  final VoidCallback? onHelpPressed;

  const OrderDetailsHeader({
    super.key,
    required this.order,
    this.onHelpPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    // Capitalize status name e.g., 'Delivered'
    final rawStatus = order.orderStatus.isNotEmpty
        ? order.orderStatus
        : 'Completed';
    final l10n = context.l10n;
    final statusText = l10n.localeName == 'en'
        ? rawStatus[0].toUpperCase() + rawStatus.substring(1).toLowerCase()
        : (orderStatusName(l10n, order.orderStatus) ??
              (order.statusLabel.isNotEmpty
                  ? order.statusLabel
                  : l10n.completed));

    // Item count string (e.g. "1 Item" or "2 Items")
    final totalItems = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final itemsCountText = l10n.orderItemsCount(totalItems);

    // Amount text e.g. "₹103"
    final amountText = '₹${order.total.toStringAsFixed(0)}';

    final subtitleText = '$statusText , $itemsCountText , $amountText';

    return AppBar(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.surfaceLight,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: primaryTextColor, size: 24),
        onPressed: () => context.backOr(),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.orderNumberCaps(
              order.orderNumber.isNotEmpty ? order.orderNumber : order.id,
            ),
            style: TextStyle(
              color: primaryTextColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitleText,
            style: TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        if (order.id.isNotEmpty && OrderChat.isOpenFor(order.orderStatus))
          if (order.hasChatPartner)
            PopupMenuButton<ChatPeer>(
              tooltip: l10n.chatOrderTitle,
              icon: Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              onSelected: (peer) => context.push(
                RouteNames.chat,
                extra: ChatArgs.forOrder(order, peer),
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: ChatPeer.restaurant,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.storefront_rounded),
                    title: Text(l10n.chatWithRestaurant),
                  ),
                ),
                PopupMenuItem(
                  value: ChatPeer.driver,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.delivery_dining_rounded),
                    title: Text(l10n.orderChatWithDeliveryPartner),
                  ),
                ),
              ],
            )
          else
            IconButton(
              tooltip: l10n.chatWithRestaurant,
              icon: Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              onPressed: () => context.push(
                RouteNames.chat,
                extra: ChatArgs.forOrder(order, ChatPeer.restaurant),
              ),
            ),
        TextButton(
          onPressed:
              onHelpPressed ??
              () {
                // There is no admin/support chat backend; Help & Support (call
                // / email / tickets) is the working channel.
                context.push(RouteNames.helpSupport);
              },
          child: Text(
            l10n.orderHelpCaps,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
