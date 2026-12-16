import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/delivery_order.dart';

/// Single source of truth for the auto-shown "Rate the customer" prompt.
class PendingCustomerRatingController extends Notifier<DeliveryOrder?> {
  @override
  DeliveryOrder? build() => null;

  void show(DeliveryOrder order) => state = order;

  void dismiss() => state = null;
}

final pendingCustomerRatingControllerProvider =
    NotifierProvider<PendingCustomerRatingController, DeliveryOrder?>(
      PendingCustomerRatingController.new,
    );
