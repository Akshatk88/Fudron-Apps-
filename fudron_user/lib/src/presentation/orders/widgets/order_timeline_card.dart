import 'package:flutter/material.dart';

import '../../../core/utils/localizations.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../utils/order_status_text.dart';

class OrderTimelineCard extends StatelessWidget {
  final OrderModel order;

  const OrderTimelineCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final primaryTextColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final dividerColor = isDark ? AppColors.borderDark : AppColors.dividerLight;

    // Partner name
    final partnerName = order.deliveryPartner?.name.isNotEmpty == true
        ? order.deliveryPartner!.name
        : '';

    final statusLower = order.orderStatus.toLowerCase();
    final isDelivered =
        statusLower == 'delivered' || statusLower == 'completed';

    return Container(
      width: double.infinity,
      color: cardBg,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Restaurant & Drop Address Timeline Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vertical timeline icons + line column
              Column(
                children: [
                  const SizedBox(height: 2),
                  // Pickup Location Pin Icon
                  Icon(
                    Icons.location_on_outlined,
                    size: 22,
                    color: secondaryTextColor,
                  ),
                  // Dotted connecting vertical line
                  const CustomDottedLine(height: 38),
                  // Delivery Home Icon
                  Icon(Icons.home_outlined, size: 22, color: primaryTextColor),
                ],
              ),
              const SizedBox(width: 16),
              // Addresses Text Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Restaurant Name (Orange)
                    Text(
                      order.restaurantName.isNotEmpty
                          ? order.restaurantName
                          : context.l10n.orderRestaurantLabel,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Restaurant Address (hidden when the order has none)
                    if (order.restaurantAddress.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        order.restaurantAddress,
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 13,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 20),
                    // Drop Location Title (Customer Name / Address Tag)
                    Text(
                      order.customerName.isNotEmpty
                          ? order.customerName
                          : context.l10n.orderDeliveryAddressTitle,
                      style: TextStyle(
                        color: primaryTextColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Drop Address Details (hidden when the order has none)
                    if (order.deliveryAddress.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        order.deliveryAddress,
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 13,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Divider(color: dividerColor, height: 1, thickness: 1),
          const SizedBox(height: 16),

          // Status & Delivery Partner Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  isDelivered ? Icons.check_rounded : Icons.access_time_rounded,
                  color: isDelivered ? AppColors.success : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDelivered
                          ? context.l10n.orderDeliveredLabel
                          : context.l10n.orderStatusWithValue(
                              context.l10n.localeName == 'en'
                                  ? order.orderStatus.toUpperCase()
                                  : (orderStatusName(
                                          context.l10n,
                                          order.orderStatus,
                                        ) ??
                                        order.orderStatus.toUpperCase()),
                            ),
                      style: TextStyle(
                        color: secondaryTextColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (partnerName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.orderByPartner(partnerName.toUpperCase()),
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Custom dotted line widget connecting pickup to delivery location
class CustomDottedLine extends StatelessWidget {
  final double height;

  const CustomDottedLine({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dotColor = isDark
        ? AppColors.textSecondaryDark.withValues(alpha: 0.5)
        : const Color(0xFFB0B0B0);

    return SizedBox(
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(4, (_) {
          return Container(
            width: 1.5,
            height: 3,
            decoration: BoxDecoration(
              color: dotColor,
              borderRadius: BorderRadius.circular(1),
            ),
          );
        }),
      ),
    );
  }
}
