import '../../core/config/api_config.dart';
import '../../core/utils/localizations.dart';

/// One line item on a placed order.
class OrderItem {
  final String itemId;
  final String name;
  final double price;
  final int quantity;
  final String imageUrl;
  final bool isVeg;
  final List<String> variants;
  final List<String> addons;
  final String cookingInstructions;
  final String specialNotes;

  const OrderItem({
    required this.itemId,
    required this.name,
    required this.price,
    required this.quantity,
    this.imageUrl = '',
    this.isVeg = false,
    this.variants = const [],
    this.addons = const [],
    this.cookingInstructions = '',
    this.specialNotes = '',
  });

  /// This line's contribution to the bill — never re-derive `price * quantity`
  /// at call sites, so every screen agrees on the same number.
  double get lineTotal => price * quantity;

  static String _optionName(Object? entry) {
    if (entry is Map) return (entry['name'] ?? entry['title'] ?? '').toString();
    return entry.toString();
  }

  factory OrderItem.fromApi(Map<String, dynamic> json) {
    return OrderItem(
      itemId: (json['itemId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      imageUrl: ApiConfig.resolveMedia(json['image'] as String?),
      isVeg: json['isVeg'] as bool? ?? false,
      variants:
          ((json['variants'] ?? json['selectedVariants']) as List?)
              ?.map(_optionName)
              .where((n) => n.isNotEmpty)
              .toList() ??
          const [],
      addons:
          ((json['addons'] ?? json['selectedAddons']) as List?)
              ?.map(_optionName)
              .where((n) => n.isNotEmpty)
              .toList() ??
          const [],
      cookingInstructions: (json['cookingInstructions'] ?? '').toString(),
      specialNotes: (json['specialNotes'] ?? '').toString(),
    );
  }
}

/// One entry of the order's audit trail.
class OrderStatusEvent {
  final DateTime? at;
  final String byRole;
  final String from;
  final String to;
  final String note;

  const OrderStatusEvent({
    this.at,
    this.byRole = '',
    this.from = '',
    this.to = '',
    this.note = '',
  });

  factory OrderStatusEvent.fromApi(Map<String, dynamic> json) {
    final raw = json['at']?.toString();
    return OrderStatusEvent(
      at: raw == null ? null : DateTime.tryParse(raw),
      byRole: (json['byRole'] ?? '').toString(),
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
    );
  }
}

/// One stage in the dynamic order timeline the tracking screen renders.
class OrderStage {
  final String status;
  final String label;
  final bool isCompleted;
  final bool isCurrent;
  final DateTime? at;

  const OrderStage({
    required this.status,
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
    this.at,
  });

  bool get isReached => isCompleted || isCurrent;
}

class OrderEta {
  final int? minutes;
  final double? distanceKm;

  /// `live` (from rider GPS) | `estimate` (no GPS yet) | `completed` |
  /// `unavailable`.
  final String source;

  /// `restaurant` — rider still collecting the food; `customer` — rider has it
  /// and is on the way to you.
  final String? target;

  const OrderEta({
    this.minutes,
    this.distanceKm,
    this.source = 'unavailable',
    this.target,
  });

  factory OrderEta.fromApi(Map<String, dynamic>? json) {
    if (json == null) return const OrderEta();
    return OrderEta(
      minutes: (json['minutes'] as num?)?.toInt(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      source: (json['source'] ?? 'unavailable').toString(),
      target: json['target']?.toString(),
    );
  }
}

/// The rider assigned to an order.
class DeliveryPartner {
  final String id;
  final String name;
  final String phone;
  final double rating;

  /// Absolute photo URL.
  final String photoUrl;

  /// Aggregate ratings count — the only "experience" figure the backend exposes
  /// (there is no total-deliveries field).
  final int totalRatings;

  /// Vehicle fields.
  final String vehicleType;
  final String vehicleNumber;

  const DeliveryPartner({
    required this.id,
    required this.name,
    required this.phone,
    this.rating = 0,
    this.photoUrl = '',
    this.totalRatings = 0,
    this.vehicleType = '',
    this.vehicleNumber = '',
  });

  bool get hasPhone => phone.trim().isNotEmpty;
  bool get hasVehicleInfo =>
      vehicleType.trim().isNotEmpty || vehicleNumber.trim().isNotEmpty;

  factory DeliveryPartner.fromApi(Map<String, dynamic> json) {
    final image =
        json['profileImage'] ?? json['profilePhoto'] ?? json['avatar'];
    final imageUrl = image is Map ? image['url'] as String? : image as String?;
    return DeliveryPartner(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['fullName'] ?? '').toString(),
      phone: (json['phone'] ?? json['phoneNumber'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      photoUrl: ApiConfig.resolveMedia(imageUrl),
      totalRatings: (json['totalRatings'] as num?)?.toInt() ?? 0,
      vehicleType: (json['vehicleType'] ?? json['vehicleName'] ?? '')
          .toString(),
      vehicleNumber: (json['vehicleNumber'] ?? '').toString(),
    );
  }
}

/// A placed order, normalized from every `/food/orders` endpoint.
double _money(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

class OrderModel {
  final String id;
  final String orderNumber;
  final String orderStatus;
  final String currentPhase;
  final String dispatchStatus;

  final String restaurantId;
  final String restaurantName;
  final String restaurantImage;
  final String restaurantAddress;

  /// Restaurant's contact number for the tracking screen's Call button.
  final String restaurantPhone;
  final double restaurantRating;
  final bool restaurantIsOpen;
  final bool restaurantIsVerified;

  final List<OrderItem> items;
  final double total;
  final double itemTotal;
  final double addonTotal;
  final double packingCharge;
  final double platformFee;
  final double deliveryCharge;
  final double taxes;
  final double itemTax;
  final double deliveryFeeGst;
  final double gstRate;
  final double deliveryFeeGstRate;
  final double couponDiscount;
  final double walletUsed;
  final double rewardDiscount;
  final double driverTip;
  final String currency;

  final String paymentMethod;
  final String paymentStatus;
  final String refundStatus;
  final String transactionId;
  final DateTime? paymentTime;
  final double refundAmount;

  final DeliveryPartner? deliveryPartner;
  final double? riderLat;
  final double? riderLng;
  final double? restaurantLat;
  final double? restaurantLng;
  final double? dropLat;
  final double? dropLng;

  final double? roadDistanceKm;
  final int? roadDurationMins;
  final OrderEta eta;

  /// When the order was promised to arrive: `etaPromise.endsAt`, else
  /// `createdAt + eta.max`.
  final DateTime? promisedBy;

  final bool dropOtpRequired;
  final bool dropOtpVerified;

  /// Handover OTP the customer reads to the rider at the door.
  final String? handoverOtp;

  final List<OrderStatusEvent> statusHistory;
  final String cancellationReason;
  final String cancelledBy;

  final DateTime? createdAt;
  final DateTime? deliveredAt;

  /// When the restaurant's acceptance window closes — the only backend signal
  /// for "estimated confirmation time" while the order sits in `created`.
  final DateTime? acceptanceDeadlineAt;

  final String deliveryAddress;
  final String customerName;
  final String customerPhone;
  final String landmark;

  /// The cooking request the customer sent with the order, if any.
  final String note;

  final double foodRating;
  final double deliveryRating;
  final String foodRatingComment;
  final String deliveryRatingComment;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.orderStatus,
    this.currentPhase = '',
    this.dispatchStatus = '',
    this.restaurantId = '',
    this.restaurantName = '',
    this.restaurantImage = '',
    this.restaurantAddress = '',
    this.restaurantPhone = '',
    this.restaurantRating = 0.0,
    this.restaurantIsOpen = false,
    this.restaurantIsVerified = false,
    this.items = const [],
    this.total = 0,
    this.itemTotal = 0,
    this.addonTotal = 0,
    this.packingCharge = 0,
    this.platformFee = 0,
    this.deliveryCharge = 0,
    this.taxes = 0,
    this.itemTax = 0,
    this.deliveryFeeGst = 0,
    this.gstRate = 5.0,
    this.deliveryFeeGstRate = 18.0,
    this.couponDiscount = 0,
    this.walletUsed = 0,
    this.rewardDiscount = 0,
    this.driverTip = 0,
    this.currency = 'INR',
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.refundStatus = 'none',
    this.transactionId = '',
    this.paymentTime,
    this.refundAmount = 0,
    this.deliveryPartner,
    this.riderLat,
    this.riderLng,
    this.restaurantLat,
    this.restaurantLng,
    this.dropLat,
    this.dropLng,
    this.roadDistanceKm,
    this.roadDurationMins,
    this.eta = const OrderEta(),
    this.promisedBy,
    this.dropOtpRequired = false,
    this.dropOtpVerified = false,
    this.handoverOtp,
    this.statusHistory = const [],
    this.cancellationReason = '',
    this.cancelledBy = '',
    this.createdAt,
    this.deliveredAt,
    this.acceptanceDeadlineAt,
    this.deliveryAddress = '',
    this.customerName = '',
    this.customerPhone = '',
    this.landmark = '',
    this.note = '',
    this.foodRating = 0.0,
    this.deliveryRating = 0.0,
    this.foodRatingComment = '',
    this.deliveryRatingComment = '',
  });

  static const _activeStatuses = {
    'pending',
    'placed',
    'created',
    'waiting',
    'accepted',
    'confirmed',
    'preparing',
    'ready',
    'ready_for_pickup',
    'reached_pickup',
    'picked_up',
    'out_for_delivery',
    'en_route_to_delivery',
    'reached_drop',
    'at_drop',
    'arriving_soon',
  };

  static const _terminal = {
    'delivered',
    'completed',
    'cancelled',
    'cancelled_by_user',
    'cancelled_by_restaurant',
    'cancelled_by_admin',
    'cancelled_by_system',
    'rejected',
    'failed',
    'expired',
    'pending_payment',
  };

  /// A restaurant rating is required to submit, so its presence alone marks the
  /// order as rated — `PATCH .../ratings` rejects a second submission.
  bool get hasRated => foodRating > 0;

  /// The bill's "Item Total" row: the backend-computed subtotal, falling back
  /// to summing item lines only for the rare order predating that field.
  double get effectiveItemTotal => itemTotal > 0
      ? itemTotal
      : items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  bool get isActive =>
      _activeStatuses.contains(orderStatus) ||
      (orderStatus.isNotEmpty && !_terminal.contains(orderStatus));
  bool get isCancelled => orderStatus.startsWith('cancelled');

  /// "GST (5%)" only when the server sent the rate; plain "GST" otherwise.
  bool get isRefundProcessed => refundStatus == 'processed';
  bool get isRefundPending => refundStatus == 'pending';

  String get refundStatusLabel => switch (refundStatus) {
    'processed' => appL10n.orderRefunded,
    'pending' => appL10n.orderRefundInProgress,
    'failed' => appL10n.orderRefundFailed,
    _ => refundStatus,
  };

  static String _firstNonEmpty(List<Object?> values) {
    for (final v in values) {
      final t = v?.toString().trim() ?? '';
      if (t.isNotEmpty && t != 'null') return t;
    }
    return '';
  }

  static String _restaurantAddressFrom(Map restaurant) {
    final direct = restaurant['address'];
    if (direct is String && direct.trim().isNotEmpty) return direct.trim();
    final location = restaurant['location'];
    if (location is Map) {
      final formatted = location['formattedAddress'] ?? location['address'];
      if (formatted is String && formatted.trim().isNotEmpty) {
        return formatted.trim();
      }
    }
    final parts = <String>[];
    for (final key in ['addressLine1', 'area', 'city']) {
      final v = restaurant[key]?.toString().trim() ?? '';
      if (v.isNotEmpty && !parts.contains(v)) parts.add(v);
    }
    return parts.join(', ');
  }

  String get gstLabel => _rateLabel(appL10n.gstLabel, gstRate);
  String get deliveryTaxLabel =>
      _rateLabel(appL10n.taxesLabel, deliveryFeeGstRate);

  static String _rateLabel(String name, double rate) {
    if (rate <= 0) return name;
    return '$name (${rate % 1 == 0 ? rate.toInt() : rate}%)';
  }

  bool get isDelivered => orderStatus == 'delivered';

  /// True while the order sits with the restaurant, before it has accepted or
  /// rejected — the "waiting for confirmation" phase.
  bool get isAwaitingAcceptance => orderStatus == 'created';

  /// "Usually confirmed within Xm Ys", derived from the backend's own
  /// acceptance window — never a guessed number.
  String? get confirmationEtaLabel {
    final deadline = acceptanceDeadlineAt;
    if (!isAwaitingAcceptance || deadline == null) return null;
    final remaining = deadline.difference(DateTime.now());
    if (remaining.isNegative) return appL10n.orderConfirmingAnyMoment;
    final mins = remaining.inMinutes;
    final secs = remaining.inSeconds % 60;
    if (mins <= 0) return appL10n.orderConfirmingWithinSecs(secs);
    return appL10n.orderUsuallyConfirmedWithin(mins, secs);
  }

  /// The backend rejects cancellation once the food is on its way.
  bool get canCancel =>
      isActive &&
      (const {'created', 'placed', 'scheduled'}.contains(orderStatus) ||
          (const {
                'confirmed',
                'preparing',
                'ready_for_pickup',
              }.contains(orderStatus) &&
              dispatchStatus != 'accepted'));

  bool get isAwaitingPayment =>
      orderStatus == 'pending_payment' ||
      (paymentMethod == 'razorpay' &&
          const {'created', 'failed'}.contains(paymentStatus) &&
          const {'created', 'placed'}.contains(orderStatus));

  bool get hasRider => deliveryPartner != null && dispatchStatus == 'accepted';

  /// A delivery partner is assigned (present with an id or a name) — only then
  /// can the customer chat with them.
  bool get hasChatPartner {
    final partner = deliveryPartner;
    if (partner == null) return false;
    return partner.id.trim().isNotEmpty || partner.name.trim().isNotEmpty;
  }

  bool get showDropOtp => dropOtpRequired && !dropOtpVerified;

  /// The live map is shown only once the food is on its way — i.e. after the
  /// rider has picked it up, per the tracking spec.
  bool get isOutForDelivery =>
      const {'picked_up', 'reached_drop'}.contains(orderStatus) ||
      const {'en_route_to_delivery', 'at_drop'}.contains(currentPhase);

  /// Human-readable stage label.
  String get statusLabel {
    switch (orderStatus) {
      case 'pending_payment':
        return appL10n.orderStatusAwaitingPayment;
      case 'created':
      case 'placed':
        return isAwaitingPayment
            ? appL10n.orderStatusAwaitingPayment
            : appL10n.orderStatusOrderPlaced;
      case 'scheduled':
        return appL10n.orderStatusScheduled;
      case 'confirmed':
        return appL10n.orderStatusConfirmed;
      case 'preparing':
        return appL10n.orderStatusPreparing;
      case 'ready_for_pickup':
        return appL10n.orderStatusReadyForPickup;
      case 'reached_pickup':
        return appL10n.orderStatusRiderAtRestaurant;
      case 'picked_up':
        return appL10n.orderStatusOnTheWay;
      case 'reached_drop':
        return appL10n.orderStatusRiderArrived;
      case 'delivered':
        return appL10n.statusDelivered;
      case 'cancelled_by_user':
        return appL10n.cancelledByYou;
      case 'cancelled_by_restaurant':
        return appL10n.cancelledByRestaurant;
      case 'cancelled_by_admin':
      case 'cancelled_by_system':
        return appL10n.cancelled;
      default:
        return orderStatus;
    }
  }

  /// Live ETA line, e.g. "Arriving in 18 mins" — recomputed server-side from
  /// the rider's live position on every order read (see [OrderEta]).
  String? get etaLabel {
    if (isDelivered || isCancelled) return null;
    final promised = _promisedMinsLeft;
    if (eta.source == 'unavailable' && promised != null) {
      return promised <= 0
          ? appL10n.orderEtaArrivingSoon
          : appL10n.orderEtaArrivingInMins(promised);
    }
    switch (eta.source) {
      case 'live':
      case 'estimate':
        final mins = eta.minutes;
        if (mins == null || mins <= 0) break;
        return eta.target == 'restaurant'
            ? appL10n.orderEtaRiderReachingRestaurantInMins(mins)
            : appL10n.orderEtaArrivingInMins(mins);
      case 'unavailable':
        return appL10n.orderEtaCalculating;
      case 'completed':
        return null;
    }
    final mins = roadDurationMins;
    if (mins == null || mins <= 0) return null;
    return appL10n.orderEtaArrivingInMins(mins);
  }

  /// A number-first version of [etaLabel] for tight spaces (the floating
  /// active-order card) — "27 min" instead of a full sentence.
  String? get compactEtaLabel {
    if (isDelivered || isCancelled) return null;
    final mins = eta.minutes ?? _promisedMinsLeft ?? roadDurationMins;
    if (mins == null || mins <= 0) return null;
    return appL10n.orderEtaMinsShort(mins);
  }

  int? get _promisedMinsLeft {
    final by = promisedBy;
    if (by == null) return null;
    return (by.difference(DateTime.now()).inSeconds / 60).ceil();
  }

  static DateTime? _promisedBy(Map<String, dynamic> json, String? created) {
    final promise = json['etaPromise'];
    if (promise is Map) {
      final ends = DateTime.tryParse('${promise['endsAt'] ?? ''}');
      if (ends != null) return ends.toLocal();
    }
    final createdAt = created == null ? null : DateTime.tryParse(created);
    final etaMap = json['eta'];
    final max = etaMap is Map
        ? etaMap['max'] as num?
        : (promise is Map ? promise['max'] as num? : null);
    if (createdAt == null || max == null || max <= 0) return null;
    return createdAt.toLocal().add(Duration(minutes: max.round()));
  }

  String? get distanceLabel {
    final km = eta.distanceKm ?? roadDistanceKm;
    if (km == null || km <= 0) return null;
    return appL10n.orderDistanceKmAway(km.toStringAsFixed(1));
  }

  /// The order's happy-path lifecycle, in order.
  static const List<String> _lifecycle = [
    'created',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'reached_pickup',
    'picked_up',
    'reached_drop',
    'delivered',
  ];

  /// A dynamic timeline the UI renders without hardcoding stages.
  List<OrderStage> get timeline {
    // Where the current status sits.
    final currentIndex = _lifecycle.indexOf(orderStatus);

    DateTime? timeFor(String status) {
      for (final e in statusHistory) {
        if (e.to == status) return e.at;
      }
      return null;
    }

    final stages = <OrderStage>[];
    for (var i = 0; i < _lifecycle.length; i++) {
      final status = _lifecycle[i];
      final reached = currentIndex >= 0 && i <= currentIndex;
      stages.add(
        OrderStage(
          status: status,
          label: _labelFor(status),
          isCompleted: reached && status != orderStatus,
          isCurrent: status == orderStatus,
          at: timeFor(status),
        ),
      );
    }
    return stages;
  }

  static String _labelFor(String status) {
    switch (status) {
      case 'created':
        return appL10n.orderStatusOrderPlaced;
      case 'confirmed':
        return appL10n.orderStageOrderConfirmed;
      case 'preparing':
        return appL10n.orderStatusPreparing;
      case 'ready_for_pickup':
        return appL10n.orderStageFoodReady;
      case 'reached_pickup':
        return appL10n.orderStatusRiderAtRestaurant;
      case 'picked_up':
        return appL10n.orderStagePickedUp;
      case 'reached_drop':
        return appL10n.orderStageArrivingAtDoor;
      case 'delivered':
        return appL10n.statusDelivered;
      default:
        return status;
    }
  }

  static String? _nonEmpty(Object? v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  static double? _coord(dynamic list, int index) {
    if (list is List && list.length > index) {
      return (list[index] as num?)?.toDouble();
    }
    return null;
  }

  factory OrderModel.fromApi(Map<String, dynamic> json) {
    // restaurantId is populated to an object on read, but a bare id elsewhere.
    final restaurant = json['restaurantId'];
    final restaurantMap = restaurant is Map
        ? restaurant.cast<String, dynamic>()
        : const <String, dynamic>{};

    final pricing =
        (json['pricing'] as Map?)?.cast<String, dynamic>() ?? const {};
    final payment =
        (json['payment'] as Map?)?.cast<String, dynamic>() ?? const {};
    final dispatch =
        (json['dispatch'] as Map?)?.cast<String, dynamic>() ?? const {};
    final deliveryState =
        (json['deliveryState'] as Map?)?.cast<String, dynamic>() ?? const {};
    final address =
        (json['deliveryAddress'] as Map?)?.cast<String, dynamic>() ?? const {};
    final ratings =
        (json['ratings'] as Map?)?.cast<String, dynamic>() ?? const {};
    final restaurantRatingMap = (ratings['restaurant'] as Map?)
        ?.cast<String, dynamic>();
    final deliveryRatingMap = (ratings['deliveryPartner'] as Map?)
        ?.cast<String, dynamic>();

    final topPartner = json['deliveryPartnerId'];
    final partner = topPartner is Map
        ? topPartner
        : dispatch['deliveryPartnerId'];
    final lastRider = ((json['lastRiderLocation'] as Map?)?['coordinates']);
    final currentLocation = (deliveryState['currentLocation'] as Map?)
        ?.cast<String, dynamic>();

    final dropOtp =
        ((json['deliveryVerification'] as Map?)?['dropOtp'] as Map?)
            ?.cast<String, dynamic>() ??
        const {};

    final created = json['createdAt']?.toString();
    final delivered = json['deliveredAt']?.toString();
    final acceptanceDeadline = json['acceptanceDeadlineAt']?.toString();

    return OrderModel(
      id: (json['_id'] ?? json['orderMongoId'] ?? '').toString(),
      orderNumber: (json['order_id'] ?? json['orderId'] ?? '').toString(),
      orderStatus: (json['orderStatus'] ?? json['status'] ?? '').toString(),
      currentPhase: (deliveryState['currentPhase'] ?? '').toString(),
      dispatchStatus: (dispatch['status'] ?? '').toString(),
      restaurantId: (restaurantMap['_id'] ?? restaurant ?? '').toString(),
      restaurantName:
          (restaurantMap['restaurantName'] ??
                  restaurantMap['name'] ??
                  json['restaurantName'] ??
                  '')
              .toString(),
      // profileImage is a string or `{ url }`; the DTOs also send a flat
      // `restaurantImage`.
      restaurantImage: ApiConfig.resolveMedia(
        (restaurantMap['profileImage'] is Map
                    ? (restaurantMap['profileImage'] as Map)['url']
                    : restaurantMap['profileImage'])
                ?.toString() ??
            json['restaurantImage']?.toString(),
      ),
      restaurantAddress: _restaurantAddressFrom(restaurantMap),
      restaurantPhone: _firstNonEmpty([
        restaurantMap['primaryContactNumber'],
        restaurantMap['phone'],
        restaurantMap['ownerPhone'],
        json['restaurantPhone'],
      ]),
      restaurantRating: (restaurantMap['rating'] as num?)?.toDouble() ?? 0.0,
      restaurantIsOpen: restaurantMap['isOpen'] as bool? ?? false,
      restaurantIsVerified: restaurantMap['isVerified'] as bool? ?? false,
      items: ((json['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => OrderItem.fromApi(e.cast<String, dynamic>()))
          .toList(),
      total: _money(pricing['total']),
      // These read the keys the API ACTUALLY sends.
      itemTotal: _money(pricing['subtotal'] ?? pricing['itemTotal']),
      addonTotal: _money(pricing['addonTotal']),
      packingCharge: _money(
        pricing['packagingFee'] ?? pricing['packingCharge'],
      ),
      platformFee: _money(pricing['platformFee']),
      deliveryCharge: _money(
        pricing['deliveryFee'] ?? pricing['deliveryCharge'],
      ),
      // Two separate tax lines server-side: tax on the food, and GST on the
      // delivery fee.
      taxes:
          _money(pricing['tax'] ?? pricing['taxes']) +
          _money(pricing['deliveryFeeGst']),
      // `taxes` is the API's alias of `tax`, not a second charge.
      itemTax: _money(pricing['tax'] ?? pricing['taxes']),
      deliveryFeeGst: _money(pricing['deliveryFeeGst']),
      // 0 = rate unknown (the server does not send it): labels then show plain
      // "GST"/"Taxes" instead of a guessed percentage.
      gstRate: _money(pricing['gstRate']),
      deliveryFeeGstRate: _money(pricing['deliveryFeeGstRate']),
      couponDiscount: _money(pricing['discount'] ?? pricing['couponDiscount']),
      walletUsed: _money(pricing['walletUsed'] ?? pricing['walletDiscount']),
      rewardDiscount: _money(pricing['rewardDiscount']),
      driverTip: _money(
        pricing['tip'] ?? pricing['driverTip'] ?? pricing['deliveryTip'],
      ),
      currency: (pricing['currency'] ?? 'INR').toString(),
      paymentMethod: (payment['method'] ?? '').toString(),
      paymentStatus: (payment['status'] ?? '').toString(),
      refundStatus: ((payment['refund'] as Map?)?['status'] ?? 'none')
          .toString(),
      transactionId: (payment['transactionId'] ?? '').toString(),
      paymentTime: payment['time'] != null
          ? DateTime.tryParse(payment['time'].toString())
          : (payment['createdAt'] != null
                ? DateTime.tryParse(payment['createdAt'].toString())
                : null),
      refundAmount:
          ((payment['refund'] as Map?)?['amount'] as num?)?.toDouble() ?? 0.0,
      deliveryPartner: partner is Map
          ? DeliveryPartner.fromApi(partner.cast<String, dynamic>())
          : null,
      riderLat:
          (currentLocation?['lat'] as num?)?.toDouble() ?? _coord(lastRider, 1),
      riderLng:
          (currentLocation?['lng'] as num?)?.toDouble() ?? _coord(lastRider, 0),
      // GeoJSON is [lng, lat] everywhere it is stored or returned.
      restaurantLat: _coord(
        (restaurantMap['location'] as Map?)?['coordinates'],
        1,
      ),
      restaurantLng: _coord(
        (restaurantMap['location'] as Map?)?['coordinates'],
        0,
      ),
      dropLat: _coord((address['location'] as Map?)?['coordinates'], 1),
      dropLng: _coord((address['location'] as Map?)?['coordinates'], 0),
      roadDistanceKm: (pricing['roadDistanceKm'] as num?)?.toDouble(),
      roadDurationMins: (pricing['roadDurationMins'] as num?)?.toInt(),
      eta: OrderEta.fromApi((json['eta'] as Map?)?.cast<String, dynamic>()),
      promisedBy: _promisedBy(json, created),
      dropOtpRequired: dropOtp['required'] as bool? ?? false,
      dropOtpVerified: dropOtp['verified'] as bool? ?? false,
      handoverOtp: _nonEmpty(json['handoverOtp']),
      statusHistory: ((json['statusHistory'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => OrderStatusEvent.fromApi(e.cast<String, dynamic>()))
          .toList(),
      cancellationReason: (json['cancellationReason'] ?? '').toString(),
      cancelledBy: (json['cancelledBy'] ?? '').toString(),
      createdAt: created == null ? null : DateTime.tryParse(created),
      deliveredAt: delivered == null ? null : DateTime.tryParse(delivered),
      acceptanceDeadlineAt: acceptanceDeadline == null
          ? null
          : DateTime.tryParse(acceptanceDeadline),
      deliveryAddress: [
        address['street'],
        address['city'],
        address['state'],
        address['zipCode'],
      ].whereType<String>().where((e) => e.trim().isNotEmpty).join(', '),
      customerName:
          (json['customerName'] ?? address['name'] ?? address['fullName'] ?? '')
              .toString(),
      customerPhone: (json['customerPhone'] ?? address['phone'] ?? '')
          .toString(),
      landmark: (address['landmark'] ?? '').toString(),
      // The cooking request is sent as `restaurantNote`; `note` is the
      // rider-facing delivery note (older orders kept it there).
      note:
          (_nonEmpty(json['restaurantNote']) ??
                  _nonEmpty(json['note']) ??
                  json['cookingRequest'] ??
                  '')
              .toString(),
      foodRating: (restaurantRatingMap?['rating'] as num?)?.toDouble() ?? 0.0,
      deliveryRating: (deliveryRatingMap?['rating'] as num?)?.toDouble() ?? 0.0,
      foodRatingComment: (restaurantRatingMap?['comment'] ?? '').toString(),
      deliveryRatingComment: (deliveryRatingMap?['comment'] ?? '').toString(),
    );
  }
}
