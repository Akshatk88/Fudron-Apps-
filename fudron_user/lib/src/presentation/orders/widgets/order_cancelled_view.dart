import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../../generated/l10n/app_localizations.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../navigation/route_names.dart';

/// Full screen shown when an order gets cancelled while the user is watching
/// it.
class OrderCancelledView extends StatelessWidget {
  const OrderCancelledView({super.key, required this.order});

  final OrderModel order;

  static const _red = Color(0xFFE53935);

  void _goHome(BuildContext context) {
    Haptics.light();
    context.go(RouteNames.home);
  }

  String _who(AppLocalizations l10n) => switch (order.orderStatus) {
    'cancelled_by_user' => l10n.orderCancelledByYouFull,
    'cancelled_by_restaurant' => l10n.orderCancelledByRestaurantFull,
    'cancelled_by_admin' => l10n.orderCancelledBySupportFull,
    'cancelled_by_system' => l10n.orderCancelledAutomatically,
    _ => l10n.orderWasCancelled,
  };

  String _reason(AppLocalizations l10n) {
    final r = order.cancellationReason.trim();
    if (r.isNotEmpty) return r;
    return switch (order.orderStatus) {
      'cancelled_by_restaurant' => l10n.orderReasonRestaurantUnable,
      'cancelled_by_system' => l10n.orderReasonRestaurantNoResponse,
      _ => l10n.orderReasonNotGiven,
    };
  }

  /// Money line: only for orders actually paid online.
  String? _refundLine(AppLocalizations l10n) {
    final paidOnline =
        order.paymentMethod.isNotEmpty &&
        order.paymentMethod != 'cod' &&
        order.paymentMethod != 'cash';
    if (!paidOnline && order.refundStatus == 'none') return null;
    final amount = order.refundAmount > 0 ? order.refundAmount : order.total;
    final rupees = '₹${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)}';
    return switch (order.refundStatus) {
      'processed' => l10n.orderRefundLineProcessed(rupees),
      'pending' => l10n.orderRefundLinePending(rupees),
      'failed' => l10n.orderRefundLineFailed(rupees),
      _ when order.paymentStatus == 'paid' => l10n.orderRefundLineWillStart(
        rupees,
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final cardColor = isDark ? AppColors.cardDark : Colors.white;
    final l10n = context.l10n;
    final refund = _refundLine(l10n);
    final orderNo = order.orderNumber.isNotEmpty ? order.orderNumber : order.id;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context);
      },
      child: Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : const Color(0xFFF4F5F7),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: textColor),
            onPressed: () => _goHome(context),
          ),
          title: Text(
            l10n.orderNumberTitle(orderNo),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: _red.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cancel_rounded,
                    color: _red,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.orderCancelledTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _who(l10n),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: secondary),
              ),
              const SizedBox(height: 24),
              _box(
                color: _red.withValues(alpha: isDark ? 0.16 : 0.07),
                border: _red.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.orderReasonLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _red,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _reason(l10n),
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _box(
                color: cardColor,
                border: isDark ? AppColors.darkBorder : const Color(0xFFE8E8E8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (order.restaurantName.isNotEmpty)
                      _row(
                        l10n.orderRestaurantLabel,
                        order.restaurantName,
                        textColor,
                        secondary,
                      ),
                    _row(l10n.orderIdTitle, '#$orderNo', textColor, secondary),
                    if (order.total > 0)
                      _row(
                        l10n.orderTotalLabel,
                        '₹${order.total.toStringAsFixed(order.total % 1 == 0 ? 0 : 2)}',
                        textColor,
                        secondary,
                      ),
                    if (refund != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 18,
                            color: order.refundStatus == 'failed'
                                ? _red
                                : order.refundStatus == 'processed'
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFB7791F),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              refund,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _goHome(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.orderSomethingElse,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    Haptics.light();
                    context.push('/orders/details/${order.id}');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,
                    side: BorderSide(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFD5D5D5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.orderViewOrderDetails,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box({
    required Color color,
    required Color border,
    required Widget child,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    ),
    child: child,
  );

  Widget _row(String label, String value, Color text, Color secondary) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: secondary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
            ),
          ],
        ),
      );
}
