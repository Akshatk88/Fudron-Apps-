import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/error/failures.dart';
import '../../data/datasources/account_remote_datasource.dart';
import '../../data/datasources/order_remote_datasource.dart';
import '../../core/utils/localizations.dart';

/// Outcome of a gateway attempt.
enum PaymentOutcome { success, failed, cancelled, pending }

class PaymentResult {
  final PaymentOutcome outcome;
  final String message;

  /// The order as the server sees it after verification.
  final Map<String, dynamic>? order;

  const PaymentResult(this.outcome, this.message, {this.order});

  bool get isSuccess => outcome == PaymentOutcome.success;
}

/// Razorpay checkout wrapper.
class PaymentGateway {
  final OrderRemoteDataSource _orders;
  final AccountRemoteDataSource _account;

  PaymentGateway(this._orders, this._account);

  /// Completes when the gateway sheet closes and verification settles.
  Completer<PaymentResult>? _pending;
  Razorpay? _razorpay;

  /// Context for the in-flight attempt, so we can settle after verification.
  String? _orderId;
  double? _topUpAmount;
  bool _isPayLaterRepayment = false;

  /// Logo shown on the checkout sheet.
  String _brandLogoUrl = AppConstants.brandLogoUrl;

  /// Lets the app supply the backend's configured business logo at runtime.
  set brandLogoUrl(String url) {
    if (url.isNotEmpty) _brandLogoUrl = url;
  }

  void _attach() {
    _razorpay?.clear();
    final rz = Razorpay();
    rz.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
    rz.on(Razorpay.EVENT_PAYMENT_ERROR, _onError);
    rz.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    _razorpay = rz;
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }

  /// Opens Razorpay for an order that has already been created server-side.
  Future<PaymentResult> payForOrder({
    required String orderId,
    required Map<String, dynamic>? razorpay,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
  }) async {
    final key = (razorpay?['key'] ?? AppConstants.razorpayKey).toString();
    if (razorpay == null || razorpay['orderId'] == null || key.isEmpty) {
      // TODO(backend): RAZORPAY_KEY_ID is unset on this deployment, so the API
      // returns `razorpay: null`. Until it's configured the order stays in
      // `pending_payment` and is swept by the expiry job.
      return PaymentResult(
        PaymentOutcome.pending,
        appL10n.paymentOnlineUnavailable,
      );
    }

    _orderId = orderId;
    _topUpAmount = null;
    return _open(
      razorpay: razorpay,
      description: appL10n.paymentDescriptionOrder,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
    );
  }

  /// Wallet top-up: creates the Razorpay order, opens the sheet, verifies.
  Future<PaymentResult> topUp({
    required double amount,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
  }) async {
    final Map<String, dynamic> razorpay;
    try {
      razorpay = await _account.createTopupOrder(amount);
    } on Failure catch (f) {
      return PaymentResult(PaymentOutcome.failed, f.message);
    }

    final key = (razorpay['key'] ?? AppConstants.razorpayKey).toString();
    if (razorpay['orderId'] == null || key.isEmpty) {
      return PaymentResult(
        PaymentOutcome.pending,
        appL10n.paymentTopUpUnavailable,
      );
    }

    _orderId = null;
    _topUpAmount = amount;
    return _open(
      razorpay: razorpay,
      description: appL10n.paymentDescriptionWalletTopUp,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
    );
  }

  Future<PaymentResult> repayPayLater({
    required Map<String, dynamic> razorpay,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
  }) {
    _orderId = null;
    _topUpAmount = null;
    _isPayLaterRepayment = true;
    return _open(
      razorpay: razorpay,
      description: appL10n.paymentDescriptionPayLaterRepayment,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
    );
  }

  Future<PaymentResult> _open({
    required Map<String, dynamic> razorpay,
    required String description,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
  }) {
    _attach();
    _pending = Completer<PaymentResult>();

    final key = (razorpay['key'] ?? AppConstants.razorpayKey).toString();
    if (key.isNotEmpty) AppConstants.razorpayKey = key;
    // Razorpay wants the bare 10-digit number.
    final digits = customerPhone.replaceAll(RegExp(r'\D'), '');
    final contact = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;

    try {
      _razorpay!.open({
        'key': key,
        'name': AppConstants.brandName,
        if (_brandLogoUrl.isNotEmpty) 'image': _brandLogoUrl,
        'theme': {'color': '#FF7A00'},
        'order_id': razorpay['orderId'],
        // Already paise from the backend — never re-multiply.
        'amount': razorpay['amount'],
        'currency': razorpay['currency'] ?? 'INR',
        'description': description,
        'prefill': {
          'contact': contact,
          if (customerEmail != null && customerEmail.isNotEmpty)
            'email': customerEmail,
          'name': customerName,
        },
        'retry': {'enabled': true, 'max_count': 3},
      });
    } catch (e) {
      _settle(
        PaymentResult(PaymentOutcome.failed, appL10n.paymentCouldNotOpen),
      );
    }

    return _pending!.future;
  }

  Future<void> _onSuccess(PaymentSuccessResponse response) async {
    final orderId = _orderId;
    final topUp = _topUpAmount;
    final isPayLaterRepayment = _isPayLaterRepayment;

    try {
      if (isPayLaterRepayment) {
        await _account.verifyPayLaterRazorpayRepayment(
          razorpayOrderId: response.orderId ?? '',
          razorpayPaymentId: response.paymentId ?? '',
          razorpaySignature: response.signature ?? '',
        );
        _settle(
          PaymentResult(
            PaymentOutcome.success,
            appL10n.paymentPayLaterDueCleared,
          ),
        );
        return;
      }

      if (topUp != null) {
        await _account.verifyTopup(
          razorpayOrderId: response.orderId ?? '',
          razorpayPaymentId: response.paymentId ?? '',
          razorpaySignature: response.signature ?? '',
          amount: topUp,
        );
        _settle(
          PaymentResult(PaymentOutcome.success, appL10n.paymentWalletToppedUp),
        );
        return;
      }

      if (orderId == null) {
        _settle(
          PaymentResult(
            PaymentOutcome.failed,
            appL10n.paymentMissingOrderReference,
          ),
        );
        return;
      }

      final verified = await _orders.verifyPayment(
        orderId: orderId,
        razorpayOrderId: response.orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      _settle(
        PaymentResult(
          PaymentOutcome.success,
          appL10n.paymentSuccessful,
          order: verified,
        ),
      );
    } catch (_) {
      // The webhook is authoritative — re-read the order instead of declaring
      // failure on a client-side verification hiccup.
      if (orderId != null) {
        try {
          final order = await _orders.getOrder(orderId);
          final status =
              ((order['order'] as Map?)?['payment'] as Map?)?['status'];
          if (status == 'paid') {
            _settle(
              PaymentResult(
                PaymentOutcome.success,
                appL10n.paymentSuccessful,
                order: order,
              ),
            );
            return;
          }
        } catch (_) {
          // fall through to pending
        }
      }
      _settle(PaymentResult(PaymentOutcome.pending, appL10n.paymentConfirming));
    }
  }

  void _onError(PaymentFailureResponse response) {
    // Razorpay reports a user-dismissed sheet as an error with this code.
    final cancelled = response.code == Razorpay.PAYMENT_CANCELLED;
    _settle(
      PaymentResult(
        cancelled ? PaymentOutcome.cancelled : PaymentOutcome.failed,
        cancelled
            ? appL10n.paymentCancelled
            : (response.message ?? appL10n.paymentFailed),
      ),
    );
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    _settle(
      PaymentResult(
        PaymentOutcome.pending,
        appL10n.paymentCompletingInWalletApp,
      ),
    );
  }

  void _settle(PaymentResult result) {
    final pending = _pending;
    _pending = null;
    _orderId = null;
    _topUpAmount = null;
    _isPayLaterRepayment = false;
    dispose();
    if (pending != null && !pending.isCompleted) pending.complete(result);
  }

  /// Convenience used by the profile wallet sheet.
  Future<void> topUpWallet({
    required BuildContext context,
    required double amount,
    required void Function(String message) onResult,
    String customerName = '',
    String customerPhone = '',
  }) async {
    final result = await topUp(
      amount: amount,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    onResult(result.message);
  }
}
