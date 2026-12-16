import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../utils/order_status_text.dart';

class PaymentDetailsCard extends StatelessWidget {
  final OrderModel order;

  const PaymentDetailsCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    final isRefunded =
        order.isRefundProcessed ||
        order.isRefundPending ||
        order.refundStatus == 'failed' ||
        order.refundAmount > 0;
    final l10n = context.l10n;
    // English shows the raw backend values upper-cased, as before; other
    // languages get a localized name where one is known.
    final isEnglish = l10n.localeName == 'en';
    final methodText = isEnglish
        ? order.paymentMethod.toUpperCase()
        : (paymentMethodName(l10n, order.paymentMethod) ??
              order.paymentMethod.toUpperCase());
    final statusText = isEnglish
        ? order.paymentStatus.toUpperCase()
        : (paymentStatusName(l10n, order.paymentStatus) ??
              order.paymentStatus.toUpperCase());

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.payment_rounded, color: textColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.orderPaymentDetails,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (order.paymentMethod.isNotEmpty)
            _buildRow(
              l10n.orderPaymentMethod,
              methodText,
              textColor,
              secondaryColor,
            ),

          if (order.paymentStatus.isNotEmpty)
            _buildRow(
              l10n.orderPaymentStatus,
              statusText,
              AppColors.statusColor(order.paymentStatus) ?? AppColors.pending,
              secondaryColor,
              isBold: true,
            ),

          if (order.transactionId.isNotEmpty)
            _buildRow(
              l10n.orderTransactionId,
              order.transactionId,
              textColor,
              secondaryColor,
            ),

          if (order.paymentTime != null)
            _buildRow(
              l10n.orderPaymentTime,
              DateFormat(
                'dd MMM yyyy, hh:mm a',
              ).format(order.paymentTime!.toLocal()),
              textColor,
              secondaryColor,
            ),

          if (isRefunded) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, thickness: 1),
            ),
            if (order.refundAmount > 0)
              _buildRow(
                l10n.orderRefundAmount,
                '${order.currency} ${order.refundAmount.toStringAsFixed(2)}',
                AppColors.success,
                secondaryColor,
                isBold: true,
              ),
            _buildRow(
              l10n.orderRefundStatus,
              order.refundStatusLabel,
              AppColors.statusColor(order.refundStatus) ?? AppColors.pending,
              secondaryColor,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(
    String label,
    String value,
    Color valColor,
    Color labelColor, {
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: labelColor)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: valColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
