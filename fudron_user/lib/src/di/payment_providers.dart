import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/payment/payment_gateway.dart';
import 'account_providers.dart';
import 'order_providers.dart';

/// Razorpay checkout wrapper.
final paymentGatewayProvider = Provider<PaymentGateway>((ref) {
  final gateway = PaymentGateway(
    ref.watch(orderRemoteDataSourceProvider),
    ref.watch(accountRemoteDataSourceProvider),
  );
  ref.onDispose(gateway.dispose);
  return gateway;
});
