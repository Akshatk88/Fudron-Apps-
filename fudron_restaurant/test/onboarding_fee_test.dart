import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';

SubscriptionSettings fee(Object price, bool active) =>
    SubscriptionSettings.fromOnboardingFee({
      'price': price,
      'isActive': active,
    });

void main() {
  test('fee applies only when switched on with a price', () {
    expect(fee(499, true).requiresOnboardingFee, isTrue);
    expect(fee(499, true).onboardingFeeTotal, 499); // no GST on top
    expect(fee(499, false).requiresOnboardingFee, isFalse);
    expect(fee(0, true).requiresOnboardingFee, isFalse);
  });

  test('payment is sent once paid, and survives the draft', () async {
    final form = RegistrationFormData();
    Map<String, String> fields(FormData d) => Map.fromEntries(d.fields);
    expect(
      fields(await form.registerFormData()).containsKey('razorpayOrderId'),
      isFalse,
    );
    form
      ..onboardingFeePaid = true
      ..razorpayOrderId = 'o'
      ..razorpayPaymentId = 'p'
      ..razorpaySignature = 's';
    final restored = RegistrationFormData()..applyDraft(form.toDraftJson(3));
    final sent = fields(await restored.registerFormData());
    expect(
      (
        sent['razorpayOrderId'],
        sent['razorpayPaymentId'],
        sent['razorpaySignature'],
      ),
      ('o', 'p', 's'),
    );
  });
}
