import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/registration/presentation/controllers/registration_controller.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_section.dart';

final _money = NumberFormat.decimalPatternDigits(
  locale: 'en_IN',
  decimalDigits: 2,
);

/// web formatMoney: ₹ + en-IN grouping, 0–2 decimals.
String formatMoney(num value) {
  var s = _money.format(value);
  if (s.endsWith('.00')) s = s.substring(0, s.length - 3);
  return '₹$s';
}

/// Step 4 — the one-time onboarding fee.
class Step4Subscription extends ConsumerStatefulWidget {
  const Step4Subscription({super.key});

  @override
  ConsumerState<Step4Subscription> createState() => _Step4SubscriptionState();
}

class _Step4SubscriptionState extends ConsumerState<Step4Subscription> {
  late final _ctrl = ref.read(registrationControllerProvider.notifier);
  late final form = _ctrl.form;

  Razorpay? _razorpay;
  bool _paying = false;
  String? _pendingOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ctrl.loadSubscription(),
    );
  }

  @override
  void dispose() {
    _razorpay?.clear();
    super.dispose();
  }

  void _toast(String message, {bool error = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : Colors.green,
      ),
    );
  }

  Future<void> _pay() async {
    setState(() => _paying = true);
    try {
      // `{ orderId, amount (rupees), currency, keyId, isMock, alreadyPaid }`
      final order = await _ctrl.createOnboardingFeeOrder();
      final orderId = (order['orderId'] ?? '').toString();
      if (orderId.isEmpty) {
        throw Exception('Payment order could not be created');
      }
      if (order['alreadyPaid'] == true ||
          order['isMock'] == true ||
          orderId.startsWith('mock_ord_')) {
        final stamp = DateTime.now().millisecondsSinceEpoch;
        _ctrl.markOnboardingFeePaid(
          orderId: orderId,
          paymentId: order['alreadyPaid'] == true ? '' : 'mock_pay_$stamp',
          signature: order['alreadyPaid'] == true ? '' : 'mock_sig_$stamp',
        );
        if (mounted) setState(() => _paying = false);
        _toast(
          order['alreadyPaid'] == true
              ? 'Onboarding fee already paid. You can submit your application.'
              : 'Payment received. You can now submit your application.',
          error: false,
        );
        return;
      }
      _pendingOrderId = orderId;
      final amountRupees = double.tryParse('${order['amount']}') ?? 0;
      _razorpay ??= Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _onError)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {
          if (mounted) setState(() => _paying = false);
        });
      _razorpay!.open({
        'key': order['keyId'],
        // Razorpay takes paise; the server reports rupees.
        'amount': (amountRupees * 100).round(),
        'currency': order['currency'] ?? 'INR',
        'order_id': _pendingOrderId,
        'name': 'Fudron',
        'description': 'Restaurant onboarding fee',
        'prefill': {
          'name': form.ownerName,
          'email': form.ownerEmail,
          'contact': form.ownerPhone,
        },
      });
    } catch (e) {
      if (mounted) setState(() => _paying = false);
      _toast(
        e
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('OnboardingApiException: ', ''),
      );
    }
  }

  void _onSuccess(PaymentSuccessResponse r) {
    _ctrl.markOnboardingFeePaid(
      orderId: r.orderId ?? _pendingOrderId ?? '',
      paymentId: r.paymentId ?? '',
      signature: r.signature ?? '',
    );
    if (mounted) setState(() => _paying = false);
    _toast(
      'Payment received. You can now submit your application.',
      error: false,
    );
  }

  void _onError(PaymentFailureResponse r) {
    if (mounted) setState(() => _paying = false);
    _toast(
      r.message?.isNotEmpty == true
          ? r.message!
          : 'Payment failed. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ui = ref.watch(registrationControllerProvider);
    final settings = ui.subscription ?? const SubscriptionSettings();
    final gstPct = (settings.gstRate * 100).toStringAsFixed(0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      children: [
        if (ui.onboardingFeeWaived)
          const OnboardingSection(
            title: 'Ready to re-apply',
            subtitle:
                'Your onboarding fee was already paid with your first '
                'application. Submit your updated details for approval.',
            children: [],
          )
        else if (ui.subscriptionFailed)
          OnboardingSection(
            title: 'Onboarding fee',
            children: [
              const Text(
                'Could not load the onboarding fee.',
                style: TextStyle(color: AppColors.error, fontSize: 13),
              ),
              TextButton(
                onPressed: _ctrl.loadSubscription,
                child: const Text('Retry'),
              ),
            ],
          )
        else if (ui.loadingSubscription || ui.subscription == null)
          const OnboardingSection(
            title: 'Onboarding fee',
            children: [
              Text('Loading...', style: TextStyle(color: Colors.black45)),
            ],
          )
        else if (settings.requiresOnboardingFee)
          _feeSection(settings, gstPct)
        else
          const OnboardingSection(
            title: 'Ready to submit',
            subtitle:
                'No onboarding fee is required. Submit your application for approval.',
            children: [],
          ),
      ],
    );
  }

  Widget _feeSection(SubscriptionSettings s, String gstPct) {
    Widget row(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return OnboardingSection(
      title: 'One-time onboarding fee',
      subtitle:
          'A one-time onboarding fee is required before your application can be submitted for approval.',
      children: [
        row('Onboarding fee', formatMoney(s.onboardingFeeAmount)),
        if (s.gstRate > 0)
          row('GST ($gstPct%)', formatMoney(s.onboardingFeeGst)),
        const Divider(),
        row('Total payable', formatMoney(s.onboardingFeeTotal), bold: true),
        const SizedBox(height: 16),
        if (form.onboardingFeePaid)
          const Row(
            children: [
              Icon(Icons.verified, color: StatusColors.success, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Payment received. You can now submit your onboarding application for approval.',
                  style: TextStyle(
                    fontSize: 12,
                    color: StatusColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          )
        else
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _paying ? null : _pay,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text(
                _paying
                    ? 'Processing payment...'
                    : 'Pay ${formatMoney(s.onboardingFeeTotal)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }
}
