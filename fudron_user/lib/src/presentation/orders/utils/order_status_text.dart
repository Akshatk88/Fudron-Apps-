import '../../../../generated/l10n/app_localizations.dart';

/// Short, localized name for a raw backend order status (the same wording the
/// order status card uses).
String? orderStatusName(AppLocalizations l10n, String status) {
  switch (status) {
    case 'created':
    case 'placed':
    case 'pending':
      return l10n.orderCardStatusPlaced;
    case 'confirmed':
    case 'accepted':
      return l10n.orderCardStatusAccepted;
    case 'preparing':
      return l10n.orderCardStatusPreparing;
    case 'ready_for_pickup':
    case 'ready':
      return l10n.orderCardStatusReadyForPickup;
    case 'reached_pickup':
      return l10n.orderCardStatusRiderAtRestaurant;
    case 'picked_up':
    case 'out_for_delivery':
    case 'en_route_to_delivery':
    case 'reached_drop':
    case 'at_drop':
    case 'arriving_soon':
      return l10n.orderCardStatusOnTheWay;
    case 'delivered':
    case 'completed':
      return l10n.statusDelivered;
    case 'cancelled':
    case 'cancelled_by_user':
    case 'cancelled_by_restaurant':
    case 'cancelled_by_admin':
    case 'cancelled_by_system':
    case 'rejected':
    case 'failed':
    case 'expired':
      return l10n.cancelled;
    default:
      return null;
  }
}

/// Localized payment-method name for a raw backend value (cash, razorpay, ...).
String? paymentMethodName(AppLocalizations l10n, String method) {
  switch (method.toLowerCase()) {
    case 'cash':
    case 'cod':
      return l10n.orderPayCashOnDelivery;
    case 'razorpay':
      return l10n.orderPayUpiCard;
    case 'razorpay_qr':
      return l10n.orderPayOnDeliveryQr;
    case 'wallet':
      return l10n.fudronWallet;
    default:
      return null;
  }
}

/// Localized payment-status name for a raw backend value.
String? paymentStatusName(AppLocalizations l10n, String status) {
  switch (status.toLowerCase()) {
    case 'paid':
    case 'success':
    case 'captured':
      return l10n.paymentStatusPaid;
    case 'pending':
    case 'created':
      return l10n.paymentStatusPending;
    case 'failed':
      return l10n.paymentStatusFailed;
    case 'refunded':
      return l10n.paymentStatusRefunded;
    default:
      return null;
  }
}
