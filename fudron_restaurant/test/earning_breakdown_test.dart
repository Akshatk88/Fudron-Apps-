import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/regular_customers/domain/regular_customer_model.dart';

void main() {
  test('earning lines add up to the server payout', () {
    // Shape of buildRestaurantEarningBreakdown (backend).
    final pricing = OrderPricingModel.fromJson({
      'subtotal': 179,
      'packagingFee': 20,
      'tax': 9,
      'total': 277,
    });
    final f = OrderFinanceModel.fromEarningBreakdown({
      'gross': 199,
      'commission': 26.85,
      'restaurantDeliveryFee': 10,
      'restaurantDiscountShare': 5,
      'quickShare': 3,
      'adjustment': -0.15,
      'netEarning': 160,
    }, pricing)!;
    final sum =
        f.itemTotal +
        f.packagingFee -
        f.restaurantDeliveryFee -
        f.commission -
        f.restaurantDiscountShare +
        f.quickShare +
        f.adjustment;
    expect(sum, closeTo(f.netPayout, 0.001));
  });

  test('earning from pricing matches the web (GST on payout deducted)', () {
    final order = OrderModel.fromJson({
      '_id': 'o1',
      'orderStatus': 'created',
      'pricing': {
        'subtotal': 200,
        'packagingFee': 20,
        'total': 300,
        'restaurantCommission': 30,
        'restaurantCommissionPercentage': 15,
        'payoutGstRate': 18,
        'restaurantGstOnPayout': 5.4,
        'quickRestaurantShare': 4,
      },
    });
    final f = order.finance!;
    expect(f.isPricingEstimate, isTrue);
    expect(f.commission, 30);
    expect(f.commissionLabel, 'Fudron service charge (15%)');
    expect(f.deductedGst, 5.4);
    expect(f.gstLabel, 'GST on payout (18%)');
    // subtotal + packaging + quick share - commission - GST on payout.
    expect(f.netPayout, closeTo(200 + 20 + 4 - 30 - 5.4, 0.001));
  });

  test('commission from the stored % when the amount is missing', () {
    final f = OrderFinanceModel.fromPricing(
      OrderPricingModel.fromJson({
        'subtotal': 100,
        'restaurantCommissionPercentage': 12.5,
      }),
    )!;
    expect(f.commission, closeTo(12.5, 0.001));
    expect(f.gstOnPayout, 0);
    expect(f.netPayout, closeTo(87.5, 0.001));
  });

  test('no restaurant split in pricing: no earning estimate', () {
    final order = OrderModel.fromJson({
      '_id': 'o2',
      'pricing': {'subtotal': 100, 'total': 150},
    });
    expect(order.finance, isNull);
  });

  test('regular customer: N/A hidden, relative photo made absolute', () {
    final c = RegularCustomer.fromJson({
      'userId': 'u',
      'name': 'N/A',
      'phone': '',
      'profileImage': '/uploads/a.webp',
      'monthlyOrderCount': 7,
      'lastOrderAt': '2026-11-20T10:15:00.000Z',
    });
    expect(c.name, '');
    expect(c.profileImage, startsWith('https://'));
    expect(c.monthlyOrderCount, 7);
    expect(c.lastOrderAt, isNotNull);
  });
}
