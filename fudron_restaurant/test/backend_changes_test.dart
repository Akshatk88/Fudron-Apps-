import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/core/services/order_alert_service.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';
import 'package:food_user_application/features/finance/domain/finance_model.dart';
import 'package:food_user_application/features/finance/domain/withdrawal_model.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';

/// The earning lines exactly as order_earnings.dart lists them.
double _lineSum(OrderFinanceModel f) =>
    f.itemTotal +
    f.packagingFee -
    f.restaurantDeliveryFee -
    f.commission -
    f.restaurantDiscountShare +
    f.quickShare -
    f.deductedGst +
    f.adjustment;

void main() {
  final pricing = OrderPricingModel.fromJson({
    'subtotal': 300,
    'packagingFee': 20,
    'tax': 15,
    'total': 375,
  });

  group('GST on payout (restaurantEarningBreakdown.util.js)', () {
    test('deducted GST line makes the lines add up to netEarning', () {
      // gross 320, commission 48 → base 272; 18% GST = 48.96 → net 223.04.
      final f = OrderFinanceModel.fromEarningBreakdown({
        'gross': 320,
        'commission': 48,
        'restaurantDeliveryFee': 0,
        'restaurantDiscountShare': 0,
        'quickShare': 0,
        'gstOnPayout': 48.96,
        'gstRate': 18,
        'isRetroactiveGstDisplay': false,
        'adjustment': 0,
        'netEarning': 223.04,
      }, pricing)!;
      expect(f.deductedGst, 48.96);
      expect(f.gstLabel, 'GST on payout (18%)');
      expect(_lineSum(f), closeTo(f.netPayout, 0.001));
    });

    test('retroactive GST is shown for records only, not deducted', () {
      // The payout was booked before GST existed: net = gross - commission.
      final f = OrderFinanceModel.fromEarningBreakdown({
        'gross': 320,
        'commission': 48,
        'gstOnPayout': 48.96,
        'gstRate': 18,
        'isRetroactiveGstDisplay': true,
        'adjustment': 0,
        'netEarning': 272,
      }, pricing)!;
      expect(f.gstOnPayout, 48.96);
      expect(f.deductedGst, 0);
      expect(_lineSum(f), closeTo(f.netPayout, 0.001));
    });

    test('fractional rate label', () {
      expect(OrderFinanceModel.formatRate(12.5), '12.5');
      expect(OrderFinanceModel.formatRate(5), '5');
    });

    test('finance cycle sums only GST that was deducted', () {
      final rows = [
        FinanceOrderRow.fromJson({
          'orderId': 'a',
          'breakdown': {'gstOnPayout': 10.5, 'isRetroactiveGstDisplay': false},
        }),
        FinanceOrderRow.fromJson({
          'orderId': 'b',
          'breakdown': {'gstOnPayout': 7, 'isRetroactiveGstDisplay': true},
        }),
        FinanceOrderRow.fromJson({'orderId': 'c'}),
      ];
      expect(rows.map((r) => r.gstOnPayout), [10.5, 0, 0]);
    });
  });

  group('FSSAI (fssaiExpiry.service.js buildFssaiInfo)', () {
    test('grace status parses', () {
      final s = FssaiStatus.tryParse({
        'status': 'grace',
        'isExpired': true,
        'isBlocked': false,
        'message': 'FSSAI expired 2 days ago.',
        'expiryDate': '2026-12-05',
        'daysLeft': -2,
        'daysExpired': 2,
        'graceDaysRemaining': 5,
      })!;
      expect(s.isInGrace, isTrue);
      expect(s.needsAttention, isTrue);
      expect(s.isBlocked, isFalse);
      expect(s.daysExpired, 2);
      expect(s.graceDaysRemaining, 5);
    });

    test('valid / missing', () {
      expect(FssaiStatus.tryParse(null), isNull);
      expect(FssaiStatus.tryParse({'status': 'valid'})!.needsAttention, false);
      expect(
        FssaiStatus.tryParse({
          'status': 'blocked',
          'isBlocked': true,
        })!.needsAttention,
        isTrue,
      );
    });

    test('new-order fssaiWarning: socket object or push string', () {
      expect(
        OrderAlertService.fssaiWarningText({'message': ' Renew now ', 'x': 1}),
        'Renew now',
      );
      expect(OrderAlertService.fssaiWarningText('Renew now'), 'Renew now');
      expect(OrderAlertService.fssaiWarningText(null), '');
      expect(OrderAlertService.fssaiWarningText('null'), '');
    });
  });

  test('withdrawal payment proof becomes an absolute URL', () {
    final w = WithdrawalModel.fromJson({
      '_id': 'w1',
      'amount': 500,
      'status': 'approved',
      'paymentProof': '/uploads/proofs/a.webp',
    });
    expect(w.paymentProof, startsWith('https://'));
    expect(w.paymentProof, endsWith('/uploads/proofs/a.webp'));
    expect(WithdrawalModel.fromJson({'_id': 'w2'}).paymentProof, '');
  });

  test('rejected login can re-apply only with a registration token', () {
    expect(const AuthRejected('no').canReapply, isFalse);
    expect(
      const AuthRejected('no', registrationToken: 'tok').canReapply,
      isTrue,
    );
  });

  group('onboarding cuisines', () {
    test('legacy values fold into Italian, unknowns dropped, max 3', () {
      expect(sanitizeCuisines(['Pizza', 'Burger', 'Chinese', 'Thai']), [
        'Italian',
        'Chinese',
      ]);
      expect(
        sanitizeCuisines(['Cafe', 'Bakery', 'Chinese', 'Italian']).length,
        maxCuisines,
      );
    });

    test('required and sent as a comma list', () async {
      final form = RegistrationFormData();
      expect(
        form.errorsForStep(1),
        contains('Please select at least one cuisine'),
      );
      form.cuisines = ['North Indian', 'Cafe'];
      expect(
        form.errorsForStep(1),
        isNot(contains('Please select at least one cuisine')),
      );
      final data = await form.stepFormData(2);
      final cuisines = data.fields.firstWhere((e) => e.key == 'cuisines');
      expect(cuisines.value, 'North Indian,Cafe');
    });

    test('server draft cuisines prefill the form', () {
      final form = RegistrationFormData()
        ..applyServerDraft({
          'cuisines': ['South Indian', 'Pizza'],
        });
      expect(form.cuisines, ['South Indian', 'Italian']);
    });
  });

  group('advertisements (advertisement.service.js toRestaurantView)', () {
    test('ad parses with billing fields and resolved image', () {
      final ad = AdvertisementModel.fromJson({
        '_id': 'abc',
        'id': 'abc',
        'adsId': 'AD-XYZ123',
        'title': 'Weekend offer',
        'description': 'Flat 20%',
        'adsType': 'Banner Promotion',
        'imageUrl': '/uploads/food/advertisements/x.webp',
        'validity': '2026-12-10 to 2026-12-20',
        'startDate': '2026-12-09T18:30:00.000Z',
        'endDate': '2026-12-20T18:29:59.999Z',
        'status': 'Approved',
        'lifecycleStatus': 'Approved',
        'adsPlaced': '07 Dec 2026',
        'duration': {'start': '10 Dec 2026', 'end': '20 Dec 2026'},
        'billable': true,
        'adCommissionPercentage': 5,
        'chargedTotal': 120.5,
        'chargedOutstanding': 20.5,
        'chargedPaidOut': 100,
        'chargedDays': 3,
        'paymentStatus': 'Charged',
        'impressions': 900,
        'clicks': 40,
      });
      expect(ad.imageUrl, startsWith('https://'));
      expect(ad.validityStartDay, '2026-12-10');
      expect(ad.validityEndDay, '2026-12-20');
      expect(ad.canTogglePause, isTrue);
      expect(ad.chargedOutstanding, 20.5);
      expect(ad.durationStart, '10 Dec 2026');
    });

    test('pending / expired ads cannot be paused; single-day validity', () {
      final pending = AdvertisementModel.fromJson({
        'id': 'p',
        'status': 'Pending',
        'lifecycleStatus': 'Pending',
        'validity': '2026-12-10',
      });
      expect(pending.canTogglePause, isFalse);
      expect(pending.validityEndDay, '2026-12-10');
      final expired = AdvertisementModel.fromJson({
        'id': 'e',
        'status': 'Expired',
        'lifecycleStatus': 'Approved',
      });
      expect(expired.canTogglePause, isFalse);
    });

    test('billing parses totals, live estimate and adjustments', () {
      final b = AdBilling.fromJson({
        'percentage': 5,
        'totals': {
          'totalCharged': 50,
          'outstanding': 10,
          'paidOut': 40,
          'chargedDays': 4,
          'earningsBase': 1000,
        },
        'allTimeTotals': {'totalCharged': 70},
        'todayAccrual': 3.25,
        'todayAds': [
          {'adsId': 'AD-1', 'amount': 3.25, 'isEstimate': true},
        ],
        'charges': [
          {
            'id': 'c1',
            'day': '2026-12-06',
            'amount': -2,
            'isAdjustment': true,
            'isSettled': false,
          },
        ],
      });
      expect(b.percentage, 5);
      expect(b.totals.outstanding, 10);
      expect(b.allTimeTotals.totalCharged, 70);
      expect(b.todayAds.single.isEstimate, isTrue);
      expect(b.charges.single.amount, -2);
      expect(b.charges.single.isAdjustment, isTrue);
    });
  });
}
