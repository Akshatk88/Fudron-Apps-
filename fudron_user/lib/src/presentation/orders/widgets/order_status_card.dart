import 'package:flutter/material.dart';
import '../../../../generated/l10n/app_localizations.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';

class OrderStatusCard extends StatelessWidget {
  final OrderModel order;

  const OrderStatusCard({super.key, required this.order});

  (Color, IconData, String, Color) _getStatusTheme(
    AppLocalizations l10n,
    String status,
  ) {
    switch (status) {
      case 'created':
      case 'placed':
      case 'pending':
        return (
          AppColors.pending,
          Icons.access_time_filled_rounded,
          l10n.orderCardStatusPlaced,
          AppColors.pending.withValues(alpha: 0.1),
        );
      case 'pending_payment':
        return (
          AppColors.pending,
          Icons.access_time_filled_rounded,
          order.statusLabel,
          AppColors.pending.withValues(alpha: 0.1),
        );
      case 'confirmed':
      case 'accepted':
        return (
          Colors.blue,
          Icons.thumb_up_rounded,
          l10n.orderCardStatusAccepted,
          Colors.blue.withValues(alpha: 0.1),
        );
      case 'preparing':
        return (
          Colors.deepOrange,
          Icons.restaurant_menu_rounded,
          l10n.orderCardStatusPreparing,
          Colors.deepOrange.withValues(alpha: 0.1),
        );
      case 'ready_for_pickup':
      case 'ready':
        return (
          Colors.amber,
          Icons.room_service_rounded,
          l10n.orderCardStatusReadyForPickup,
          Colors.amber.withValues(alpha: 0.1),
        );
      case 'reached_pickup':
        return (
          Colors.indigo,
          Icons.storefront_rounded,
          l10n.orderCardStatusRiderAtRestaurant,
          Colors.indigo.withValues(alpha: 0.1),
        );
      case 'picked_up':
      case 'out_for_delivery':
      case 'en_route_to_delivery':
      case 'reached_drop':
      case 'at_drop':
      case 'arriving_soon':
        return (
          AppColors.primary,
          Icons.delivery_dining_rounded,
          l10n.orderCardStatusOnTheWay,
          AppColors.primaryAlpha(0.1),
        );
      case 'delivered':
      case 'completed':
        return (
          AppColors.success,
          Icons.check_circle_rounded,
          l10n.statusDelivered,
          AppColors.success.withValues(alpha: 0.1),
        );
      case 'cancelled':
      case 'cancelled_by_user':
      case 'cancelled_by_restaurant':
      case 'cancelled_by_admin':
      case 'cancelled_by_system':
      case 'rejected':
      case 'failed':
      case 'expired':
        return (
          AppColors.error,
          Icons.cancel_rounded,
          l10n.cancelled,
          AppColors.error.withValues(alpha: 0.1),
        );
      default:
        return (
          Colors.grey,
          Icons.info_rounded,
          order.statusLabel,
          Colors.grey.withValues(alpha: 0.1),
        );
    }
  }

  String _getSubTitle(AppLocalizations l10n, String status) {
    if (order.isDelivered) return l10n.orderSubDelivered;
    if (order.isCancelled) return l10n.orderSubCancelled;
    if (order.isRefundProcessed) return l10n.orderSubRefundProcessed;
    if (order.isRefundPending) return l10n.orderSubRefundInitiated;

    if (order.isAwaitingAcceptance) return l10n.orderSubAwaitingRestaurant;
    if (status == 'preparing') return l10n.orderSubPreparing;
    if (order.isOutForDelivery) return l10n.orderSubRiderOnTheWay;

    return l10n.orderSubProcessing;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final (iconColor, icon, title, bgColor) = _getStatusTheme(
      l10n,
      order.orderStatus,
    );
    final subtitle = _getSubTitle(l10n, order.orderStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: iconColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              shape: BoxShape.circle,
              boxShadow: isDark
                  ? []
                  : [
                      BoxShadow(
                        color: iconColor.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: iconColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? Colors.white70
                        : AppColors.textPrimaryLight.withValues(alpha: 0.8),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
