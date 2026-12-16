import 'dart:convert';

String? _extractUserId(dynamic value) {
  if (value is Map) return (value['_id'] ?? value['id'])?.toString();
  if (value is String && value.isNotEmpty) return value;
  return null;
}

class OrderItem {
  const OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.variantName,
    this.isVeg,
    this.notes,
  });

  final String name;
  final double price;
  final int quantity;
  final String? variantName;

  final bool? isVeg;
  final String? notes;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      name: json['name'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      variantName: json['variantName'] as String?,
      isVeg: json['isVeg'] as bool?,
      notes: json['notes'] as String?,
    );
  }
}

class GeoPoint {
  const GeoPoint({required this.lat, required this.lng});
  final double lat;
  final double lng;

  static GeoPoint? fromCoordinates(dynamic coordinates) {
    if (coordinates is! List || coordinates.length < 2) return null;
    final lng = (coordinates[0] as num?)?.toDouble();
    final lat = (coordinates[1] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return GeoPoint(lat: lat, lng: lng);
  }

  /// A point from separate latitude / longitude values (numbers or numeric
  /// strings).
  static GeoPoint? fromLatLng(dynamic lat, dynamic lng) {
    double? n(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
    final la = n(lat);
    final lo = n(lng);
    if (la == null || lo == null) return null;
    if (!la.isFinite || !lo.isFinite || la.abs() > 90 || lo.abs() > 180) {
      return null;
    }
    if (la == 0 && lo == 0) return null;
    return GeoPoint(lat: la, lng: lo);
  }

  /// Reads a location out of whichever shape the server used.
  static GeoPoint? fromAny(Map<String, dynamic> json) {
    final location = json['location'];
    if (location is Map<String, dynamic>) {
      final fromList = fromCoordinates(location['coordinates']);
      if (fromList != null) return fromList;
      final fromMap = fromLatLng(
        location['latitude'] ?? location['lat'],
        location['longitude'] ?? location['lng'] ?? location['lon'],
      );
      if (fromMap != null) return fromMap;
    }
    return fromLatLng(
      json['latitude'] ?? json['lat'] ?? json['addrLat'],
      json['longitude'] ?? json['lng'] ?? json['lon'] ?? json['addrLng'],
    );
  }
}

class RestaurantInfo {
  const RestaurantInfo({
    required this.name,
    this.phone,
    this.addressLine1,
    this.area,
    this.city,
    this.profileImage,
    this.coverImage,
    this.coverImages = const [],
    this.galleryImages = const [],
    this.menuImages = const [],
    this.location,
  });

  final String name;
  final String? phone;
  final String? addressLine1;
  final String? area;
  final String? city;
  final String? profileImage;

  /// Single hero image for the restaurant page.
  final String? coverImage;
  final List<String> coverImages;

  final List<String> galleryImages;
  final List<String> menuImages;
  final GeoPoint? location;

  String get address => [
    addressLine1,
    area,
    city,
  ].where((e) => e != null && e.isNotEmpty).join(', ');

  /// What Google Maps searches when the restaurant has no map pin: the name
  /// helps it find the exact outlet, the address narrows it down.
  String get mapsQuery =>
      [name, address].where((e) => e.trim().isNotEmpty).join(', ');

  /// All restaurant-uploaded photos (cover + menu media first, profile logo
  /// last as a fallback), deduped and with empty/null entries removed, for use
  /// in a gallery viewer.
  List<String> get allImages {
    final seen = <String>{};
    final result = <String>[];
    for (final url in [
      // Premises photos first: they are the ones taken for this exact purpose.
      ...galleryImages,
      ?coverImage,
      ...coverImages,
      ...menuImages,
      ?profileImage,
    ]) {
      if (url.isNotEmpty && seen.add(url)) result.add(url);
    }
    return result;
  }

  String? get displayImage {
    if (galleryImages.isNotEmpty) return galleryImages.first;
    if (coverImage != null && coverImage!.isNotEmpty) return coverImage;
    if (coverImages.isNotEmpty) return coverImages.first;
    if (menuImages.isNotEmpty) return menuImages.first;
    return profileImage;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<String>().where((e) => e.isNotEmpty).toList();
  }

  factory RestaurantInfo.fromJson(Map<String, dynamic> json) {
    final loc = json['location'] is Map ? json['location'] as Map : const {};
    String? str(dynamic v) => v is String && v.trim().isNotEmpty ? v : null;
    return RestaurantInfo(
      name: json['restaurantName'] as String? ?? json['name'] as String? ?? '',
      phone:
          str(json['phone']) ??
          str(json['primaryContactNumber']) ??
          str(json['ownerPhone']),
      addressLine1:
          str(json['addressLine1']) ??
          str(json['address']) ??
          str(loc['addressLine1']) ??
          str(loc['formattedAddress']) ??
          str(loc['address']),
      area: str(json['area']) ?? str(loc['area']),
      city: str(json['city']) ?? str(loc['city']),
      profileImage: json['profileImage'] as String?,
      coverImage: json['coverImage'] as String?,
      coverImages: _stringList(json['coverImages']),
      galleryImages: _stringList(json['galleryImages']),
      menuImages: _stringList(json['menuImages']),
      location: GeoPoint.fromAny(json),
    );
  }
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.street,
    this.additionalDetails,
    this.city,
    this.state,
    this.phone,
    this.location,
  });

  final String street;
  final String? additionalDetails;
  final String? city;
  final String? state;
  final String? phone;
  final GeoPoint? location;

  String get fullAddress => [
    street,
    additionalDetails,
    city,
  ].where((e) => e != null && e.isNotEmpty).join(', ');

  /// What Google Maps searches when the drop address has no map pin.
  String get mapsQuery => [
    street,
    additionalDetails,
    city,
    state,
  ].where((e) => e != null && e.trim().isNotEmpty).join(', ');

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) {
    return DeliveryAddress(
      street: json['street'] as String? ?? json['address'] as String? ?? '',
      additionalDetails: json['additionalDetails'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      phone: json['phone'] as String?,
      location: GeoPoint.fromAny(json),
    );
  }
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.orderCode,
    required this.orderStatus,
    required this.currentPhase,
    required this.restaurant,
    required this.deliveryAddress,
    required this.items,
    required this.customerName,
    required this.customerPhone,
    this.customerId,
    this.customerPhoto,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.total,
    required this.riderEarning,
    this.riderTip = 0,
    required this.dropOtpRequired,
    required this.dropOtpVerified,
    this.deliveryInstructions,
    this.cookingNote,
    this.pickupDistanceKm,
    this.tripDistanceKm,
    this.tripDurationMins,
    this.acceptanceDeadlineAt,
    this.amountToCollect,
    this.acceptedAt,
  });

  final String id;
  final String orderCode;
  final String orderStatus;
  final String currentPhase;
  final RestaurantInfo restaurant;
  final DeliveryAddress deliveryAddress;
  final List<OrderItem> items;
  final String customerName;
  final String customerPhone;
  final String? customerId;
  final String? customerPhoto;
  final String paymentMethod;
  final String paymentStatus;
  final double total;
  final double riderEarning;

  /// Customer tip for this delivery — already included in [riderEarning], shown
  /// separately ("incl. ₹X tip").
  final double riderTip;
  final bool dropOtpRequired;
  final bool dropOtpVerified;
  final String? deliveryInstructions;
  final String? cookingNote;
  final double? pickupDistanceKm;
  final double? tripDistanceKm;
  final double? tripDurationMins;
  final DateTime? acceptanceDeadlineAt;

  /// When this rider accepted the order (server `dispatch.acceptedAt`), used
  /// for "Delivered in X mins".
  final DateTime? acceptedAt;

  /// What to take at the door (server `amountToCollect`): for a partial payment
  /// only the cash part, 0 once paid.
  final double? amountToCollect;

  /// The cash to collect from the customer: [amountToCollect] when the server
  /// sends it, else the order total as before.
  double get cashToCollect => amountToCollect ?? total;

  /// Part of the bill the customer already paid from their wallet.
  bool get isPartiallyPrepaid =>
      amountToCollect != null &&
      amountToCollect! > 0 &&
      amountToCollect! < total;

  bool get isCashOnDelivery => paymentMethod == 'cash';
  bool get isPaid => paymentStatus == 'paid';

  /// Still heading to / waiting at the restaurant — the food hasn't been picked
  /// up.
  bool get isBeforePickup =>
      (currentPhase == 'en_route_to_pickup' || currentPhase == 'at_pickup') &&
      !const {'picked_up', 'reached_drop', 'delivered'}.contains(orderStatus);

  DeliveryOrder copyWith({bool? dropOtpRequired, bool? dropOtpVerified}) {
    return DeliveryOrder(
      id: id,
      orderCode: orderCode,
      orderStatus: orderStatus,
      currentPhase: currentPhase,
      restaurant: restaurant,
      deliveryAddress: deliveryAddress,
      items: items,
      customerName: customerName,
      customerPhone: customerPhone,
      customerId: customerId,
      customerPhoto: customerPhoto,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      total: total,
      riderEarning: riderEarning,
      riderTip: riderTip,
      dropOtpRequired: dropOtpRequired ?? this.dropOtpRequired,
      dropOtpVerified: dropOtpVerified ?? this.dropOtpVerified,
      deliveryInstructions: deliveryInstructions,
      cookingNote: cookingNote,
      pickupDistanceKm: pickupDistanceKm,
      tripDistanceKm: tripDistanceKm,
      tripDurationMins: tripDurationMins,
      acceptanceDeadlineAt: acceptanceDeadlineAt,
      amountToCollect: amountToCollect,
      acceptedAt: acceptedAt,
    );
  }

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) {
    final pricing = json['pricing'] as Map<String, dynamic>? ?? {};
    final payment = json['payment'] as Map<String, dynamic>? ?? {};
    final deliveryState = json['deliveryState'] as Map<String, dynamic>? ?? {};
    final deliveryVerification =
        json['deliveryVerification'] as Map<String, dynamic>? ?? {};
    final dropOtp =
        deliveryVerification['dropOtp'] as Map<String, dynamic>? ?? {};
    final restaurantJson = json['restaurantId'];
    final addressJson = json['deliveryAddress'] as Map<String, dynamic>?;

    double n(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0.0;
    double? nNullable(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse('$v');
    String? str(dynamic v) => v is String && v.trim().isNotEmpty ? v : null;

    final populated = restaurantJson is Map<String, dynamic>
        ? RestaurantInfo.fromJson(restaurantJson)
        : null;
    final flatLocation = json['restaurantLocation'] is Map<String, dynamic>
        ? GeoPoint.fromAny(json['restaurantLocation'] as Map<String, dynamic>)
        : null;
    final restaurant = RestaurantInfo(
      name: (populated?.name.isNotEmpty ?? false)
          ? populated!.name
          : (str(json['restaurantName']) ?? ''),
      phone: populated?.phone ?? str(json['restaurantPhone']),
      addressLine1: populated?.addressLine1 ?? str(json['restaurantAddress']),
      area: populated?.area,
      city: populated?.city,
      profileImage: populated?.profileImage ?? str(json['restaurantImage']),
      coverImage: populated?.coverImage,
      coverImages: populated?.coverImages ?? const [],
      galleryImages: populated?.galleryImages ?? const [],
      menuImages: populated?.menuImages ?? const [],
      location:
          populated?.location ??
          flatLocation ??
          GeoPoint.fromLatLng(json['restaurant_lat'], json['restaurant_lng']),
    );

    var deliveryAddress = addressJson != null
        ? DeliveryAddress.fromJson(addressJson)
        : const DeliveryAddress(street: '');
    if (deliveryAddress.street.isEmpty || deliveryAddress.location == null) {
      final customerLoc = json['customerLocation'] is Map<String, dynamic>
          ? GeoPoint.fromAny(json['customerLocation'] as Map<String, dynamic>)
          : null;
      deliveryAddress = DeliveryAddress(
        street: deliveryAddress.street.isNotEmpty
            ? deliveryAddress.street
            : (str(json['customerAddress']) ?? ''),
        additionalDetails: deliveryAddress.additionalDetails,
        city: deliveryAddress.city,
        state: deliveryAddress.state,
        phone: deliveryAddress.phone,
        location: deliveryAddress.location ?? customerLoc,
      );
    }

    // What to take at the door.
    final rawAmountToCollect = json['amountToCollect'];
    final double? amountToCollect;
    if (rawAmountToCollect != null) {
      amountToCollect = n(rawAmountToCollect);
    } else if (payment['amountDue'] != null) {
      amountToCollect = payment['status'] == 'paid'
          ? 0
          : n(payment['amountDue']);
    } else {
      amountToCollect = null;
    }

    return DeliveryOrder(
      id: (json['_id'] ?? json['orderMongoId'] ?? '').toString(),
      orderCode:
          json['order_id'] as String? ?? json['orderId'] as String? ?? '',
      orderStatus:
          json['orderStatus'] as String? ?? json['status'] as String? ?? '',
      currentPhase:
          deliveryState['currentPhase'] as String? ?? 'en_route_to_pickup',
      restaurant: restaurant,
      deliveryAddress: deliveryAddress,
      items: (json['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(OrderItem.fromJson)
          .toList(),
      customerName: json['customerName'] as String? ?? '',
      customerPhone: json['customerPhone'] as String? ?? '',
      customerId: _extractUserId(json['userId']),
      customerPhoto:
          json['customerPhoto'] as String? ??
          json['customerImage'] as String? ??
          (json['userId'] is Map
              ? (json['userId']['profilePhoto'] as String? ??
                    json['userId']['image'] as String?)
              : null),
      paymentMethod:
          json['paymentMethod'] as String? ??
          payment['method'] as String? ??
          'cash',
      paymentStatus: payment['status'] as String? ?? 'cod_pending',
      total: (pricing['total'] as num?)?.toDouble() ?? n(json['total']),
      riderEarning: n(
        json['riderEarning'] ??
            json['earnings'] ??
            json['earningAmount'] ??
            json['deliveryEarning'],
      ),
      riderTip: n(json['riderTip'] ?? pricing['riderTip']),
      dropOtpRequired: dropOtp['required'] as bool? ?? false,
      dropOtpVerified: dropOtp['verified'] as bool? ?? false,
      deliveryInstructions:
          json['note'] as String? ?? json['deliveryInstructions'] as String?,
      cookingNote: json['cookingNote'] as String?,
      pickupDistanceKm: nNullable(json['pickupDistanceKm']),
      tripDistanceKm: nNullable(
        json['tripDistanceKm'] ??
            json['distanceKm'] ??
            json['deliveryDistanceKm'] ??
            pricing['deliveryDistanceKm'],
      ),
      tripDurationMins: nNullable(json['tripDurationMins']),
      acceptanceDeadlineAt: json['acceptanceDeadlineAt'] != null
          ? DateTime.tryParse(json['acceptanceDeadlineAt'].toString())
          : null,
      amountToCollect: amountToCollect,
      acceptedAt: () {
        final d = json['dispatch'];
        final raw = d is Map ? (d['acceptedAt'] ?? d['assignedAt']) : null;
        return raw == null
            ? null
            : DateTime.tryParse(raw.toString())?.toLocal();
      }(),
    );
  }

  factory DeliveryOrder.fromRealtimePayload(Map<String, dynamic> data) {
    double n(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0.0;
    double? nNullable(dynamic v) =>
        v == null ? null : ((v is num) ? v.toDouble() : double.tryParse('$v'));

    List<OrderItem> parseItems(dynamic itemsData) {
      if (itemsData != null) {
        try {
          final List<dynamic> list = itemsData is String
              ? jsonDecode(itemsData)
              : itemsData;
          final parsed = list
              .whereType<Map>()
              .map((m) => OrderItem.fromJson(Map<String, dynamic>.from(m)))
              .toList();
          if (parsed.isNotEmpty) return parsed;
        } catch (_) {}
      }
      return const [];
    }

    final resolvedId =
        (data['orderMongoId'] ??
                data['id'] ??
                data['_id'] ??
                data['orderId'] ??
                '')
            .toString();
    final resolvedOrderCode =
        (data['orderDisplayId'] ??
                data['orderId'] ??
                data['orderCode'] ??
                resolvedId)
            .toString();

    Map<String, dynamic>? asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : null;
    final restaurantLocation = asMap(data['restaurantLocation']);
    final customerLocation = asMap(data['customerLocation']);
    final deliveryAddressJson = asMap(data['deliveryAddress']);
    final payment = asMap(data['payment']) ?? const <String, dynamic>{};
    final restaurantAddress = data['restaurantAddress']?.toString();
    final customerAddress = data['customerAddress']?.toString();
    DateTime? deadline = data['acceptanceDeadlineAt'] != null
        ? DateTime.tryParse(data['acceptanceDeadlineAt'].toString())
        : null;
    final timeoutSec = nNullable(
      data['offerTimeoutSec'] ?? asMap(data['dispatch'])?['offerTimeoutSec'],
    );
    if (deadline == null && timeoutSec != null && timeoutSec > 0) {
      deadline = DateTime.now().add(Duration(seconds: timeoutSec.round()));
    }

    return DeliveryOrder(
      id: resolvedId,
      orderCode: resolvedOrderCode,
      orderStatus:
          data['orderStatus'] as String? ?? data['status']?.toString() ?? '',
      currentPhase: data['currentPhase'] as String? ?? 'en_route_to_pickup',
      restaurant: RestaurantInfo(
        name: data['restaurantName'] as String? ?? '',
        phone: data['restaurantPhone']?.toString(),
        addressLine1:
            (restaurantAddress != null && restaurantAddress.isNotEmpty)
            ? restaurantAddress
            : restaurantLocation?['address']?.toString(),
        area: restaurantLocation?['area']?.toString(),
        city: restaurantLocation?['city']?.toString(),
        location:
            GeoPoint.fromLatLng(data['pickupLat'], data['pickupLng']) ??
            (restaurantLocation != null
                ? GeoPoint.fromAny(restaurantLocation)
                : null),
      ),
      deliveryAddress: DeliveryAddress(
        street: (customerAddress != null && customerAddress.isNotEmpty)
            ? customerAddress
            : (deliveryAddressJson?['street']?.toString() ?? ''),
        city: deliveryAddressJson?['city']?.toString(),
        state: deliveryAddressJson?['state']?.toString(),
        location:
            GeoPoint.fromLatLng(data['dropLat'], data['dropLng']) ??
            (customerLocation != null
                ? GeoPoint.fromAny(customerLocation)
                : null) ??
            (deliveryAddressJson != null
                ? GeoPoint.fromAny(deliveryAddressJson)
                : null),
      ),
      items: parseItems(data['items']),
      customerName: data['customerName'] as String? ?? '',
      customerPhone: data['customerPhone'] as String? ?? '',
      customerId: _extractUserId(data['userId'] ?? data['customerId']),
      customerPhoto:
          data['customerPhoto'] as String? ?? data['customerImage'] as String?,
      paymentMethod:
          data['paymentMethod'] as String? ??
          payment['method']?.toString() ??
          'cash',
      paymentStatus:
          data['paymentStatus'] as String? ??
          payment['status']?.toString() ??
          'cod_pending',
      total: n(data['total'] ?? asMap(data['pricing'])?['total']),
      riderEarning: n(data['riderEarning'] ?? data['earnings']),
      riderTip: n(data['riderTip']),
      dropOtpRequired: false,
      dropOtpVerified: false,
      pickupDistanceKm: nNullable(data['pickupDistanceKm']),
      tripDistanceKm: nNullable(
        data['tripDistanceKm'] ??
            data['distanceKm'] ??
            data['deliveryDistanceKm'],
      ),
      tripDurationMins: nNullable(data['tripDurationMins']),
      acceptanceDeadlineAt: deadline,
      amountToCollect: nNullable(data['amountToCollect']),
    );
  }
}
