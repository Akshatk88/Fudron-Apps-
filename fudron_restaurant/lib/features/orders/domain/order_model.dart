import 'package:food_user_application/core/utils/mongo_id.dart';

class OrderItemModel {
  OrderItemModel({
    required this.name,
    required this.variantName,
    required this.quantity,
    required this.price,
    required this.isVeg,
    required this.notes,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    return OrderItemModel(
      name: (json['name'] ?? '').toString(),
      variantName: (json['variantName'] ?? '').toString(),
      quantity: (asNum(json['quantity']) ?? 1).toInt(),
      price: asNum(json['price'])?.toDouble() ?? 0,
      isVeg: json['isVeg'] == true,
      notes: (json['notes'] ?? '').toString(),
    );
  }

  final String name;
  final String variantName;
  final int quantity;
  final double price;
  final bool isVeg;
  final String notes;
}

/// Drop-off address snapshot — captured on the order at checkout time, so it
/// stays correct even if the customer later edits/deletes the saved address.
class DeliveryAddressModel {
  DeliveryAddressModel({
    required this.label,
    required this.recipientName,
    required this.street,
    required this.additionalDetails,
    required this.city,
    required this.state,
    required this.zipCode,
    required this.phone,
  });

  factory DeliveryAddressModel.fromJson(Map<String, dynamic> json) {
    return DeliveryAddressModel(
      label: (json['label'] ?? '').toString(),
      recipientName: (json['fullName'] ?? json['name'] ?? '').toString(),
      street: (json['street'] ?? '').toString(),
      additionalDetails: (json['additionalDetails'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      zipCode: (json['zipCode'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
    );
  }

  final String label;
  final String recipientName;
  final String street;
  final String additionalDetails;
  final String city;
  final String state;
  final String zipCode;
  final String phone;

  bool get isEmpty => street.isEmpty && city.isEmpty;

  String get fullAddress => [
    street,
    additionalDetails,
    city,
    state,
    zipCode,
  ].where((s) => s.isNotEmpty).join(', ');
}

/// Full fare breakdown — mirrors `pricingSchema` on the backend order model.
class OrderPricingModel {
  OrderPricingModel({
    required this.subtotal,
    required this.tax,
    required this.packagingFee,
    required this.deliveryFee,
    required this.platformFee,
    required this.discount,
    required this.couponCode,
    required this.total,
    this.riderTip = 0,
    this.restaurantCommission = 0,
    this.restaurantCommissionPercentage = 0,
    this.payoutGstRate = 0,
    this.restaurantGstOnPayout = 0,
    this.quickRestaurantShare = 0,
    this.deliveryDistanceKm,
  });

  factory OrderPricingModel.fromJson(Map<String, dynamic> json) {
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    double nonNeg(dynamic v) {
      final n = asNum(v)?.toDouble() ?? 0;
      return n.isFinite && n > 0 ? n : 0;
    }

    var quickShare = nonNeg(json['quickRestaurantShare']);
    if (quickShare <= 0) {
      final pcts = json['quickSharePcts'];
      final pct = pcts is Map ? nonNeg(pcts['restaurant']) : 0.0;
      final fee = nonNeg(json['quickDeliveryFee']);
      if (pct > 0 && fee > 0) {
        quickShare = (fee * pct / 100 * 100).roundToDouble() / 100;
      }
    }
    final distanceKm = nonNeg(json['deliveryDistanceKm']);
    return OrderPricingModel(
      deliveryDistanceKm: distanceKm > 0 ? distanceKm : null,
      subtotal: asNum(json['subtotal'])?.toDouble() ?? 0,
      tax: asNum(json['tax'])?.toDouble() ?? 0,
      packagingFee: asNum(json['packagingFee'])?.toDouble() ?? 0,
      deliveryFee: asNum(json['deliveryFee'])?.toDouble() ?? 0,
      platformFee: asNum(json['platformFee'])?.toDouble() ?? 0,
      discount: asNum(json['discount'])?.toDouble() ?? 0,
      couponCode: (json['couponCode'] ?? '').toString(),
      total: asNum(json['total'])?.toDouble() ?? 0,
      riderTip: asNum(json['riderTip'])?.toDouble() ?? 0,
      restaurantCommission: nonNeg(json['restaurantCommission']),
      restaurantCommissionPercentage: nonNeg(
        json['restaurantCommissionPercentage'],
      ),
      payoutGstRate: nonNeg(json['payoutGstRate']),
      restaurantGstOnPayout: nonNeg(json['restaurantGstOnPayout']),
      quickRestaurantShare: quickShare,
    );
  }

  final double subtotal;
  final double tax;
  final double packagingFee;
  final double deliveryFee;
  final double platformFee;
  final double discount;
  final String couponCode;
  final double total;

  /// The customer's tip for the delivery partner.
  final double riderTip;

  // The restaurant's split, sent to the restaurant (and admin) only.

  /// Fudron's commission (service charge) on the items, in rupees.
  final double restaurantCommission;

  final double? deliveryDistanceKm;

  /// The commission rate used for [restaurantCommission], in %.
  final double restaurantCommissionPercentage;

  /// Admin GST-on-payout rate (%) frozen on the order.
  final double payoutGstRate;

  /// GST on the restaurant's payout, deducted from its earning.
  final double restaurantGstOnPayout;

  /// Quick-delivery bonus credited to the restaurant.
  final double quickRestaurantShare;

  /// True when the server sent the restaurant's commission split, so the
  /// earning can be worked out from the pricing alone.
  bool get hasRestaurantSplit =>
      restaurantCommission > 0 || restaurantCommissionPercentage > 0;
}

/// What the order is worth to the restaurant — the server's `finance` block on
/// every restaurant order (list, details, status updates, `new_order`).
class OrderFinanceModel {
  OrderFinanceModel({
    required this.itemTotal,
    required this.packagingFee,
    required this.commission,
    required this.restaurantDiscountShare,
    required this.discount,
    required this.taxAmount,
    required this.totalCustomerPaid,
    required this.netPayout,
    required this.isSettled,
    required this.settledAt,
    this.restaurantDeliveryFee = 0,
    this.quickShare = 0,
    this.adjustment = 0,
    this.gstOnPayout = 0,
    this.gstRate = 0,
    this.isRetroactiveGstDisplay = false,
    this.commissionRate = 0,
    this.isPricingEstimate = false,
  });

  static OrderFinanceModel? fromPricing(OrderPricingModel pricing) {
    if (!pricing.hasRestaurantSplit) return null;
    final subtotal = pricing.subtotal;
    var commission = pricing.restaurantCommission;
    if (commission <= 0 && subtotal > 0) {
      commission =
          (subtotal * pricing.restaurantCommissionPercentage).roundToDouble() /
          100;
    }
    final rate = pricing.restaurantCommissionPercentage > 0
        ? pricing.restaurantCommissionPercentage
        : (commission > 0 && subtotal > 0
              ? double.parse((commission / subtotal * 100).toStringAsFixed(1))
              : 0.0);
    final gst = pricing.restaurantGstOnPayout;
    final net =
        subtotal +
        pricing.packagingFee +
        pricing.quickRestaurantShare -
        commission -
        gst;
    return OrderFinanceModel(
      itemTotal: subtotal,
      packagingFee: pricing.packagingFee,
      commission: commission,
      restaurantDiscountShare: 0,
      discount: pricing.discount,
      taxAmount: pricing.tax,
      totalCustomerPaid: pricing.total,
      netPayout: net > 0 ? net : 0,
      isSettled: false,
      settledAt: null,
      quickShare: pricing.quickRestaurantShare,
      gstOnPayout: gst,
      gstRate: pricing.payoutGstRate,
      commissionRate: rate,
      isPricingEstimate: true,
    );
  }

  /// Null when the payload has no usable `finance` block (older server, or a
  /// socket payload without it) — callers then fetch the order details.
  static OrderFinanceModel? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    final netPayout = asNum(json['netPayout'])?.toDouble();
    if (netPayout == null) return null;
    return OrderFinanceModel(
      itemTotal: asNum(json['itemTotal'])?.toDouble() ?? 0,
      packagingFee: asNum(json['packagingFee'])?.toDouble() ?? 0,
      commission: asNum(json['commission'])?.toDouble() ?? 0,
      restaurantDiscountShare:
          asNum(json['restaurantDiscountShare'])?.toDouble() ?? 0,
      discount: asNum(json['discount'])?.toDouble() ?? 0,
      taxAmount: asNum(json['taxAmount'])?.toDouble() ?? 0,
      totalCustomerPaid: asNum(json['totalCustomerPaid'])?.toDouble() ?? 0,
      netPayout: netPayout,
      isSettled: json['isSettled'] == true,
      settledAt: DateTime.tryParse((json['settledAt'] ?? '').toString()),
    );
  }

  static OrderFinanceModel? fromEarningBreakdown(
    dynamic raw,
    OrderPricingModel pricing,
  ) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    final net = asNum(json['netEarning'])?.toDouble();
    if (net == null) return null;
    final gross = asNum(json['gross'])?.toDouble();
    final itemTotal = gross != null
        ? (gross - pricing.packagingFee).clamp(0, double.infinity).toDouble()
        : pricing.subtotal;
    return OrderFinanceModel(
      itemTotal: itemTotal,
      packagingFee: pricing.packagingFee,
      commission: asNum(json['commission'])?.toDouble() ?? 0,
      restaurantDiscountShare:
          asNum(json['restaurantDiscountShare'])?.toDouble() ?? 0,
      discount:
          (asNum(json['menuDiscount'])?.toDouble() ?? 0) +
          (asNum(json['couponDiscount'])?.toDouble() ?? 0),
      taxAmount: pricing.tax,
      totalCustomerPaid: pricing.total,
      netPayout: net,
      isSettled: false,
      settledAt: null,
      restaurantDeliveryFee:
          asNum(json['restaurantDeliveryFee'])?.toDouble() ?? 0,
      quickShare: asNum(json['quickShare'])?.toDouble() ?? 0,
      adjustment: asNum(json['adjustment'])?.toDouble() ?? 0,
      gstOnPayout: asNum(json['gstOnPayout'])?.toDouble() ?? 0,
      gstRate: asNum(json['gstRate'])?.toDouble() ?? 0,
      isRetroactiveGstDisplay: json['isRetroactiveGstDisplay'] == true,
    );
  }

  final double itemTotal;
  final double packagingFee;
  final double commission;

  /// The part of the customer's discount the restaurant funds.
  final double restaurantDiscountShare;
  final double discount;
  final double taxAmount;
  final double totalCustomerPaid;

  /// Delivery fee the restaurant sponsors (free delivery it pays for).
  final double restaurantDeliveryFee;

  /// Quick-delivery bonus credited to the restaurant.
  final double quickShare;

  /// Refund scaling / rounding the server applied; may be negative.
  final double adjustment;

  /// GST on the restaurant's payout (admin `payoutGstRate`, applied after the
  /// service charge) and the rate used, from the settlement ledger.
  final double gstOnPayout;
  final double gstRate;

  final bool isRetroactiveGstDisplay;

  /// Commission rate (%) for the service-charge label, when known.
  final double commissionRate;

  /// Worked out from the order's pricing ([fromPricing]) rather than sent as a
  /// `finance` block or read from the settlement ledger.
  final bool isPricingEstimate;

  /// "Fudron service charge (15%)" — with the rate only when known.
  String get commissionLabel => commissionRate > 0
      ? 'Fudron service charge (${formatRate(commissionRate)}%)'
      : 'Fudron service charge';

  /// The GST actually taken out of [netPayout] (0 for a retroactive display).
  double get deductedGst => isRetroactiveGstDisplay ? 0 : gstOnPayout;

  /// "GST on payout (5%)" — with the rate only when the server sent one.
  String get gstLabel =>
      gstRate > 0 ? 'GST on payout (${formatRate(gstRate)}%)' : 'GST on payout';

  static String formatRate(double rate) => rate == rate.roundToDouble()
      ? rate.toStringAsFixed(0)
      : rate.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  /// What the restaurant receives for this order.
  final double netPayout;
  final bool isSettled;
  final DateTime? settledAt;
}

class OrderModel {
  OrderModel({
    required this.id,
    required this.displayId,
    required this.customerName,
    required this.customerPhone,
    required this.items,
    required this.deliveryAddress,
    required this.pricing,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderStatus,
    required this.dispatchStatus,
    required this.riderName,
    required this.riderPhone,
    required this.riderRating,
    required this.cancelledBy,
    required this.cancellationReason,
    required this.sendCutlery,
    required this.note,
    required this.deliveryInstructions,
    required this.acceptanceDeadlineAt,
    required this.createdAt,
    this.statusTimes = const {},
    this.orderType = 'delivery',
    this.isScheduled = false,
    this.scheduledAt,
    this.releaseAt,
    this.finance,
    this.etaMinutes,
  });

  factory OrderModel.fromJson(Map<String, dynamic> rawJson) {
    final json = (rawJson['order'] is Map)
        ? Map<String, dynamic>.from(rawJson['order'] as Map)
        : rawJson;
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    final user = json['userId'];
    final userMap = user is Map ? user : null;
    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    final pricing = asMap(json['pricing']);
    final pricingModel = OrderPricingModel.fromJson(pricing);
    final payment = asMap(json['payment']);
    final dispatch = asMap(json['dispatch']);
    final deliveryAddress = asMap(json['deliveryAddress']);
    final rider = dispatch['deliveryPartnerId'];
    final riderMap = rider is Map ? rider : null;
    final rawItems = json['items'];
    final items = (rawItems is List ? rawItems : const [])
        .whereType<Map>()
        .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return OrderModel(
      id: (json['_id'] ?? json['orderMongoId'] ?? '').toString(),
      displayId: (json['order_id'] ?? json['orderId'] ?? '').toString(),
      customerName:
          (json['customerName'] ??
                  json['userName'] ??
                  userMap?['name'] ??
                  deliveryAddress['recipientName'] ??
                  deliveryAddress['name'] ??
                  'Customer')
              .toString(),
      customerPhone:
          (json['customerPhone'] ??
                  json['userPhone'] ??
                  userMap?['phone'] ??
                  deliveryAddress['phone'] ??
                  '')
              .toString(),
      items: items,
      deliveryAddress: DeliveryAddressModel.fromJson(deliveryAddress),
      pricing: pricingModel,
      total: asNum(json['total'] ?? pricing['total'])?.toDouble() ?? 0,
      paymentMethod: (payment['method'] ?? '').toString(),
      paymentStatus: (payment['status'] ?? '').toString(),
      orderStatus: (json['orderStatus'] ?? json['status'] ?? '').toString(),
      dispatchStatus: (dispatch['status'] ?? 'unassigned').toString(),
      riderName: (riderMap?['name'] ?? riderMap?['fullName'] ?? '').toString(),
      riderPhone: (riderMap?['phone'] ?? riderMap?['phoneNumber'] ?? '')
          .toString(),
      riderRating: riderMap != null
          ? asNum(riderMap['rating'])?.toDouble()
          : null,
      cancelledBy: (json['cancelledBy'] ?? '').toString(),
      cancellationReason: (json['cancellationReason'] ?? '').toString(),
      sendCutlery: json['sendCutlery'] == true,
      note: (json['note'] ?? '').toString(),
      deliveryInstructions: (json['deliveryInstructions'] ?? '').toString(),
      acceptanceDeadlineAt: DateTime.tryParse(
        (json['acceptanceDeadlineAt'] ?? '').toString(),
      ),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          timeFromMongoId(
            (json['_id'] ?? json['orderMongoId'] ?? '').toString(),
          ) ??
          DateTime.now(),
      etaMinutes: _etaMinutes(json),
      statusTimes: _parseStatusTimes(json['statusHistory']),
      orderType: (json['orderType'] ?? 'delivery').toString(),
      isScheduled: json['isScheduled'] == true,
      scheduledAt: DateTime.tryParse((json['scheduledAt'] ?? '').toString()),
      releaseAt: DateTime.tryParse((json['releaseAt'] ?? '').toString()),
      finance:
          OrderFinanceModel.tryParse(json['finance']) ??
          OrderFinanceModel.fromPricing(pricingModel),
    );
  }

  final String id;
  final String displayId;
  final String customerName;
  final String customerPhone;
  final List<OrderItemModel> items;
  final DeliveryAddressModel deliveryAddress;
  final OrderPricingModel pricing;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final String dispatchStatus;
  final String riderName;
  final String riderPhone;
  final double? riderRating;
  final String cancelledBy;
  final String cancellationReason;
  final bool sendCutlery;
  final String note;
  final String deliveryInstructions;
  final DateTime? acceptanceDeadlineAt;
  final DateTime createdAt;

  /// The delivery time promised when the order was placed, in minutes
  /// (`etaPromise.max`, else `estimatedDeliveryTime`, as on the web).
  final int? etaMinutes;

  static int? _etaMinutes(Map<String, dynamic> json) {
    final promise = json['etaPromise'];
    final raw =
        (promise is Map ? promise['max'] : null) ??
        json['estimatedDeliveryTime'];
    final minutes = raw is num ? raw : num.tryParse('${raw ?? ''}');
    return minutes != null && minutes > 0 ? minutes.round() : null;
  }

  /// `delivery` or `takeaway` (the customer collects; no rider is involved).
  final String orderType;

  /// Placed and paid in advance for the customer's chosen slot ([scheduledAt]).
  final bool isScheduled;
  final DateTime? scheduledAt;

  /// When a scheduled order starts ringing as a new order (~40 min before the
  /// slot).
  final DateTime? releaseAt;

  /// The restaurant's earning on this order; null until the server sends it.
  final OrderFinanceModel? finance;

  /// The food value of the order — the server's item total, or the subtotal
  /// while [finance] is not known yet.
  double get itemTotal => finance?.itemTotal ?? pricing.subtotal;

  /// What the restaurant receives after commission, when known.
  double? get restaurantEarning => finance?.netPayout;

  bool get isTakeaway => orderType == 'takeaway';

  /// A scheduled order still waiting for its release time.
  bool get isAwaitingRelease =>
      isScheduled &&
      orderStatus == 'created' &&
      releaseAt != null &&
      // Slack for a device clock running behind the server's.
      releaseAt!.isAfter(DateTime.now().add(const Duration(minutes: 2)));

  /// Takeaway orders are handed over at the counter against the customer's
  /// pickup code — possible from acceptance until the order is collected.
  bool get canHandOver =>
      isTakeaway &&
      const {
        'confirmed',
        'preparing',
        'ready_for_pickup',
      }.contains(orderStatus);

  String get formattedDisplayId {
    final clean = displayId.trim();
    if (clean.isEmpty) return id;
    if (clean.toUpperCase().startsWith('FOD-')) return clean;
    return 'FOD-$clean';
  }

  OrderModel copyWith({
    String? id,
    String? displayId,
    String? customerName,
    String? customerPhone,
    List<OrderItemModel>? items,
    DeliveryAddressModel? deliveryAddress,
    OrderPricingModel? pricing,
    double? total,
    String? paymentMethod,
    String? paymentStatus,
    String? orderStatus,
    String? dispatchStatus,
    String? riderName,
    String? riderPhone,
    double? riderRating,
    String? cancelledBy,
    String? cancellationReason,
    bool? sendCutlery,
    String? note,
    String? deliveryInstructions,
    DateTime? acceptanceDeadlineAt,
    DateTime? createdAt,
    Map<String, DateTime>? statusTimes,
    OrderFinanceModel? finance,
  }) {
    return OrderModel(
      id: id ?? this.id,
      displayId: displayId ?? this.displayId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      items: items ?? this.items,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      pricing: pricing ?? this.pricing,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      orderStatus: orderStatus ?? this.orderStatus,
      dispatchStatus: dispatchStatus ?? this.dispatchStatus,
      riderName: riderName ?? this.riderName,
      riderPhone: riderPhone ?? this.riderPhone,
      riderRating: riderRating ?? this.riderRating,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      sendCutlery: sendCutlery ?? this.sendCutlery,
      note: note ?? this.note,
      deliveryInstructions: deliveryInstructions ?? this.deliveryInstructions,
      acceptanceDeadlineAt: acceptanceDeadlineAt ?? this.acceptanceDeadlineAt,
      createdAt: createdAt ?? this.createdAt,
      statusTimes: statusTimes ?? this.statusTimes,
      orderType: orderType,
      isScheduled: isScheduled,
      scheduledAt: scheduledAt,
      releaseAt: releaseAt,
      finance: finance ?? this.finance,
      etaMinutes: etaMinutes,
    );
  }

  bool get isAllVeg => items.isNotEmpty && items.every((item) => item.isVeg);
  bool get isCancelled => orderStatus.startsWith('cancelled');
  bool get hasRider => riderName.isNotEmpty;

  /// Whether the offer can be pushed to delivery partners again — any time
  /// after the restaurant accepts and before a rider does.
  bool get canResendToRiders =>
      !isTakeaway &&
      const {
        'confirmed',
        'preparing',
        'ready_for_pickup',
        'ready',
      }.contains(orderStatus) &&
      dispatchStatus != 'accepted';

  /// When each status was reached, from the server's own status history.
  final Map<String, DateTime> statusTimes;

  /// How far along the delivery is, as a step index into the order timeline: 0
  /// accepted, 1 preparing, 2 ready, 3 picked up, 4 delivered.
  int get deliveryStepIndex {
    if (_isAtOrPast('delivered')) return 4;
    if (_isAtOrPast('picked_up')) return 3;
    if (_isAtOrPast('ready_for_pickup')) return 2;
    if (_isAtOrPast('preparing')) return 1;
    return 0;
  }

  bool get isPickedUp => deliveryStepIndex >= 3;
  bool get isDelivered => deliveryStepIndex >= 4;

  DateTime? get pickedUpAt => statusTimes['picked_up'];
  DateTime? get deliveredAt => statusTimes['delivered'];

  /// Whether the order has reached [milestone] or anything after it.
  bool _isAtOrPast(String milestone) {
    if (statusTimes.containsKey(milestone)) return true;
    final current = _lifecycleRank(orderStatus);
    final target = _lifecycleRank(milestone);
    return current >= 0 && target >= 0 && current >= target;
  }

  static int _lifecycleRank(String status) {
    const order = [
      'created',
      'confirmed',
      'preparing',
      'ready_for_pickup',
      'reached_pickup',
      'picked_up',
      'reached_drop',
      'delivered',
      'completed',
    ];
    return order.indexOf(status);
  }

  static Map<String, DateTime> _parseStatusTimes(dynamic raw) {
    final result = <String, DateTime>{};
    if (raw is! List) return result;
    for (final entry in raw) {
      if (entry is! Map) continue;
      final to = entry['to']?.toString();
      final at = DateTime.tryParse(entry['at']?.toString() ?? '');
      if (to == null || to.isEmpty || at == null) continue;
      result.putIfAbsent(to, () => at);
    }
    return result;
  }

  /// Restaurant-facing lifecycle bucket — matches the 7 tabs on the Orders
  /// screen.
  String get restaurantBucket {
    if (isCancelled) return 'cancelled';
    switch (orderStatus) {
      case 'created':
      // A scheduled order the server has released to the kitchen; it still
      // needs Accept/Reject (backend sends `new_order` for it).
      case 'placed':
      case 'confirmed':
        return 'new';
      case 'preparing':
        return 'preparing';
      case 'ready_for_pickup':
        return 'ready';
      case 'reached_pickup':
      case 'picked_up':
      case 'reached_drop':
        return 'out_for_delivery';
      case 'delivered':
        return 'completed';
      default:
        return 'other';
    }
  }
}
