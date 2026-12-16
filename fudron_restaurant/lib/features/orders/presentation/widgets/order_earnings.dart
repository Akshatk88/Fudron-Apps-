import 'package:flutter/material.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';

class OrderEarningsBreakdown extends StatelessWidget {
  const OrderEarningsBreakdown({
    super.key,
    required this.order,
    this.fontSize = 14,
  });

  final OrderModel order;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final finance = order.finance;

    Widget row(String label, double amount, {String sign = ''}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: Colors.grey, fontSize: fontSize),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$sign₹${amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: fontSize,
                color: sign == '− ' ? AppColors.error : null,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row('Item total', order.itemTotal),
        if (finance != null) ...[
          if (finance.packagingFee > 0)
            row('Packaging', finance.packagingFee, sign: '+ '),
          if (finance.restaurantDeliveryFee > 0)
            row(
              'Delivery fee you pay',
              finance.restaurantDeliveryFee,
              sign: '− ',
            ),
          if (finance.commission > 0)
            row(finance.commissionLabel, finance.commission, sign: '− '),
          if (finance.restaurantDiscountShare > 0)
            row(
              'Discount you fund',
              finance.restaurantDiscountShare,
              sign: '− ',
            ),
          if (finance.quickShare > 0)
            row('Quick delivery bonus', finance.quickShare, sign: '+ '),
          // After the quick share and before any adjustment, as on the web.
          if (finance.deductedGst > 0)
            row(finance.gstLabel, finance.deductedGst, sign: '− '),
          if (finance.adjustment != 0)
            row(
              'Adjustment',
              finance.adjustment.abs(),
              sign: finance.adjustment < 0 ? '− ' : '+ ',
            ),
          const SizedBox(height: 4),
          if (order.isCancelled)
            const _CancelledEarning()
          else
            OrderEarningHighlight(amount: finance.netPayout),
          if (finance.isRetroactiveGstDisplay && finance.gstOnPayout > 0) ...[
            const SizedBox(height: 8),
            Text(
              '${finance.gstLabel}: ₹${finance.gstOnPayout.toStringAsFixed(2)}. '
              'This order was placed before GST-on-payout started — shown '
              'here for your records only, your earning above was not '
              'reduced.',
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
          if (!order.isCancelled && finance.totalCustomerPaid > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Customer paid ₹${finance.totalCustomerPaid.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ],
      ],
    );
  }
}

class _CancelledEarning extends StatelessWidget {
  const _CancelledEarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Icon(Icons.block, color: Colors.grey, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Order cancelled — no earning',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The highlighted "You'll receive ₹…" line.
class OrderEarningHighlight extends StatelessWidget {
  const OrderEarningHighlight({super.key, required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet,
            color: AppColors.primaryDark,
            size: 20,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "You'll receive",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '₹${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: AppColors.primaryDeep,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
