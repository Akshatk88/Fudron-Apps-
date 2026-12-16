import '../../core/config/api_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/error/failures.dart';
import '../../core/network/api_client.dart';
import '../models/cart_item_model.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/order_pricing.dart';

/// Transport for cart sync and the order lifecycle.
class OrderRemoteDataSource {
  final ApiClient _client;

  const OrderRemoteDataSource(this._client);

  /// The server id of the variant the cart line named.
  static String _variantIdFor(FoodModel food, String variantName) {
    for (final v in food.variants) {
      if (v.name == variantName ||
          v.id == variantName ||
          v.serverId == variantName) {
        return v.id;
      }
    }
    return variantName;
  }

  /// Item payload shared by `/calculate` and `POST /orders`.
  static Map<String, dynamic> itemPayload(CartItemModel item) {
    final variantName =
        (item.selectedVariant != null && item.selectedVariant!.isNotEmpty)
        ? item.selectedVariant!
        : null;
    final hasVariant = variantName != null && variantName.isNotEmpty;
    // `selectedVariantPrice` is the delta over the base price (it can be
    // negative for a smaller portion).
    final variantPrice = hasVariant
        ? (item.food.price + item.selectedVariantPrice).clamp(
            0,
            double.infinity,
          )
        : item.food.price;

    final resolvedVariantId = hasVariant
        ? _variantIdFor(item.food, variantName)
        : null;

    return {
      'itemId': item.food.id,
      'name': item.food.name,
      // Required by the order validator (`type: 'food' | 'quick'`).
      'type': 'food',
      if (item.food.restaurantId.isNotEmpty) 'sourceId': item.food.restaurantId,
      'price': variantPrice,
      'quantity': item.quantity,
      'isVeg': item.food.isVeg,
      if (item.food.imageUrl.isNotEmpty) 'image': item.food.imageUrl,
      if (hasVariant) ...{
        'variantId': resolvedVariantId,
        'variantName': variantName,
        'variantPrice': variantPrice,
      },
      if (item.specialInstructions?.isNotEmpty ?? false)
        'notes': item.specialInstructions,
    };
  }

  /// Every order line for a cart: the dish itself, then one line per chosen
  /// add-on.
  static List<Map<String, dynamic>> itemsPayload(List<CartItemModel> items) {
    final out = <Map<String, dynamic>>[];
    for (final item in items) {
      out.add(itemPayload(item));
      for (final addon in item.selectedAddonDetails) {
        if (addon.id.isEmpty) continue;
        out.add({
          'itemId': addon.id,
          'name': addon.name,
          'type': 'food',
          if (item.food.restaurantId.isNotEmpty)
            'sourceId': item.food.restaurantId,
          'price': addon.price,
          'quantity': item.quantity,
          'isVeg': addon.isVeg,
          if (addon.imageUrl.isNotEmpty) 'image': addon.imageUrl,
        });
      }
      if (item.selectedAddonDetails.isEmpty) {
        for (final addonId in item.selectedAddons) {
          if (addonId.isEmpty) continue;
          out.add({
            'itemId': addonId,
            'name': 'Add-on',
            'type': 'food',
            if (item.food.restaurantId.isNotEmpty)
              'sourceId': item.food.restaurantId,
            'price': 0,
            'quantity': item.quantity,
          });
        }
      }
    }
    return out;
  }

  /// The `/calculate` pricing echoed back, trimmed to what the create-order
  /// `pricingSchema` accepts.
  static Map<String, dynamic> _pricingPayload(Map<String, dynamic> raw) {
    double? num0(Object? v) {
      final d = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
      if (d == null || !d.isFinite) return null;
      return d < 0 ? 0 : d;
    }

    final out = <String, dynamic>{
      'subtotal': num0(raw['subtotal']) ?? 0,
      'total': num0(raw['total']) ?? 0,
    };
    for (final key in const [
      'tax',
      'packagingFee',
      'deliveryFee',
      'totalDeliveryFee',
      'userDeliveryFee',
      'restaurantDeliveryFee',
      'sponsoredKm',
      'platformFee',
      'discount',
    ]) {
      final v = num0(raw[key]);
      if (v != null) out[key] = v;
    }
    final distance = num0(raw['deliveryDistanceKm']);
    if (distance != null) out['deliveryDistanceKm'] = distance;
    if (raw['sponsoredDelivery'] is bool) {
      out['sponsoredDelivery'] = raw['sponsoredDelivery'];
    }
    final sponsorType = raw['deliverySponsorType'];
    if (sponsorType is String) out['deliverySponsorType'] = sponsorType;
    out['currency'] = (raw['currency'] ?? 'INR').toString();
    final coupon = raw['couponCode'];
    if (coupon is String && coupon.isNotEmpty) out['couponCode'] = coupon;
    return out;
  }

  /// The validator requires exactly 10 digits for `customerPhone`; the stored
  /// profile phone may carry a country code (`+91…` / `91…`).
  static String _tenDigitPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  /// The validator only accepts `^[A-Za-z][A-Za-z\s.'-]{1,49}$`.
  static String? _recipientName(String name) {
    final cleaned = name
        .replaceAll(RegExp(r"[^A-Za-z\s.'-]"), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(RegExp(r"^[^A-Za-z]+"), '');
    if (cleaned.length < 2) return null;
    return cleaned.length > 50 ? cleaned.substring(0, 50).trim() : cleaned;
  }

  /// `POST /food/orders/calculate` — the only source of truth for the bill.
  Future<OrderCalculation> calculate({
    required List<CartItemModel> items,
    required String restaurantId,
    String? deliveryAddressId,
    Map<String, dynamic>? address,
    String? zoneId,
    String? couponCode,
    String deliveryMode = 'basic',
    DateTime? scheduledAt,
  }) async {
    final payload = {
      'orderType': 'food',
      'items': itemsPayload(items),
      'restaurantId': restaurantId,
      // Server-saved addresses only; a device-only `local:` id makes the server
      // answer "Delivery address not found".
      if (deliveryAddressId != null &&
          deliveryAddressId.isNotEmpty &&
          !deliveryAddressId.startsWith('local:'))
        'deliveryAddressId': deliveryAddressId,
      // Without a saved-address id the server needs the coordinates.
      'address': ?address,
      'zoneId': ?zoneId,
      'couponCode': ?couponCode,
      'deliveryMode': deliveryMode,
      'scheduledAt': ?scheduledAt?.toUtc().toIso8601String(),
    };

    // Print Calculate API Request Payload
    // ignore: avoid_print
    print('[CALCULATE API REQUEST] URL: ${ApiPaths.orderCalculate}');
    // ignore: avoid_print
    print('[CART PAYLOAD] $payload');

    try {
      final data = await _client.post<Map<String, dynamic>>(
        ApiPaths.orderCalculate,
        body: payload,
      );
      // ignore: avoid_print
      print('[CALCULATE API RESPONSE] Status: 200/201 SUCCESS');
      // ignore: avoid_print
      print('[CART RESPONSE] $data');
      return OrderCalculation.fromApi(data);
    } catch (e, stackTrace) {
      // ignore: avoid_print
      print('[CALCULATE API ERROR] order_remote_datasource.dart:L46 Error: $e');
      // ignore: avoid_print
      print('[CALCULATE API STACKTRACE] $stackTrace');
      rethrow;
    }
  }

  /// `POST /food/orders`.
  Future<Map<String, dynamic>> placeOrder({
    required List<CartItemModel> items,
    required String restaurantId,
    required String restaurantName,
    required Map<String, dynamic> address,
    required Map<String, dynamic> pricing,
    required String customerName,
    required String customerPhone,
    String paymentMethod = 'razorpay',
    String deliveryMode = 'basic',
    String? note,
    String? deliveryInstructions,
    bool sendCutlery = false,
    String? zoneId,
    String? deliveryAddressId,
    String? couponCode,
  }) async {
    final phone = _tenDigitPhone(customerPhone);
    final name = _recipientName(customerName);
    final addressId =
        (deliveryAddressId != null &&
            deliveryAddressId.isNotEmpty &&
            !deliveryAddressId.startsWith('local:'))
        ? deliveryAddressId
        : (address['_id']?.toString());
    String? clip(String? s) {
      final t = s?.trim() ?? '';
      if (t.isEmpty) return null;
      return t.length > 240 ? t.substring(0, 240) : t;
    }

    final appliedCoupon = couponCode ?? pricing['couponCode']?.toString();

    final payload = {
      'orderType': 'food',
      'items': itemsPayload(items),
      'address': address,
      if (addressId != null && addressId.isNotEmpty)
        'deliveryAddressId': addressId,
      'restaurantId': restaurantId,
      if (restaurantName.isNotEmpty) 'restaurantName': restaurantName,
      // Both are validated only when present: name must be letters, phone
      // exactly 10 digits.
      'customerName': ?name,
      if (phone.length == 10) 'customerPhone': phone,
      'pricing': _pricingPayload(pricing),
      if (appliedCoupon != null && appliedCoupon.isNotEmpty)
        'couponCode': appliedCoupon,
      // Enum: cash | razorpay | razorpay_qr | card | wallet.
      'paymentMethod': paymentMethod,
      'deliveryMode': deliveryMode,
      'restaurantNote': ?clip(note),
      'note': ?clip(deliveryInstructions),
      'sendCutlery': sendCutlery,
      if (zoneId != null && zoneId.isNotEmpty) 'zoneId': zoneId,
    };

    // ignore: avoid_print
    print('[CHECKOUT PAYLOAD] $payload');

    final startedAt = DateTime.now();
    try {
      final res = await _client.post<Map<String, dynamic>>(
        ApiPaths.orders,
        body: payload,
      );
      // ignore: avoid_print
      print('[CHECKOUT RESPONSE] $res');
      return res;
    } on ServerFailure catch (e) {
      final recovered = await _recoverPlacedOrder(
        restaurantId: restaurantId,
        since: startedAt,
        paymentMethod: paymentMethod,
      );
      if (recovered != null) return recovered;
      // ignore: avoid_print
      print('[CHECKOUT PLACE ORDER ERROR] Error: $e');
      rethrow;
    } catch (e, stackTrace) {
      // ignore: avoid_print
      print('[CHECKOUT PLACE ORDER ERROR] Error: $e');
      // ignore: avoid_print
      print('[CHECKOUT PLACE ORDER STACKTRACE] $stackTrace');
      rethrow;
    }
  }

  /// Finds the order this device just created when the create call answered
  /// 5xx, and rebuilds the `{ order, razorpay }` the create call would have
  /// returned.
  Future<Map<String, dynamic>?> _recoverPlacedOrder({
    required String restaurantId,
    required DateTime since,
    required String paymentMethod,
  }) async {
    try {
      final list = await getOrders(page: 1, limit: 5);
      final threshold = since.toUtc().subtract(const Duration(minutes: 3));
      Map<String, dynamic>? match;
      for (final o in list.orders) {
        final createdRaw = o['createdAt']?.toString();
        final created = createdRaw != null
            ? DateTime.tryParse(createdRaw)
            : null;
        if (created != null && created.toUtc().isBefore(threshold)) continue;
        final r = o['restaurantId'];
        final rid =
            (r is Map ? (r['_id'] ?? r['restaurantId'] ?? r['id']) : r)
                ?.toString() ??
            '';
        final rCustomId =
            (r is Map ? r['restaurantId'] : null)?.toString() ?? '';
        final rMongoId = (r is Map ? r['_id'] : null)?.toString() ?? '';
        if (restaurantId.isNotEmpty && rid.isNotEmpty) {
          if (rid != restaurantId &&
              rCustomId != restaurantId &&
              rMongoId != restaurantId) {
            continue;
          }
        }
        match = o;
        break;
      }
      if (match == null && list.orders.isNotEmpty) {
        final first = list.orders.first;
        final createdRaw = first['createdAt']?.toString();
        final created = createdRaw != null
            ? DateTime.tryParse(createdRaw)
            : null;
        if (created == null || !created.toUtc().isBefore(threshold)) {
          match = first;
        }
      }
      if (match == null) return null;
      final id = (match['_id'] ?? match['orderMongoId'] ?? '').toString();
      if (id.isEmpty) return null;
      Map<String, dynamic> order = match;
      try {
        final detail = await getOrder(id);
        final detailOrder = detail['order'];
        if (detailOrder is Map) {
          order = detailOrder.cast<String, dynamic>();
        }
      } catch (_) {}
      Map<String, dynamic>? razorpay;
      final method = paymentMethod == 'card' ? 'razorpay' : paymentMethod;
      if (method == 'razorpay') {
        final payment = (order['payment'] as Map?)?.cast<String, dynamic>();
        final rzOrderId = (payment?['razorpay'] as Map?)?['orderId']
            ?.toString();
        final due =
            (payment?['amountDue'] as num?) ??
            ((order['pricing'] as Map?)?['total'] as num?);
        if (rzOrderId != null &&
            rzOrderId.isNotEmpty &&
            due != null &&
            AppConstants.razorpayKey.isNotEmpty) {
          razorpay = {
            'key': AppConstants.razorpayKey,
            'orderId': rzOrderId,
            'amount': (due * 100).round(),
            'currency': 'INR',
          };
        }
      }
      return {'order': order, 'razorpay': razorpay, 'recovered': true};
    } catch (_) {
      return null;
    }
  }

  /// `POST /food/orders/verify-payment` — all four fields required.
  Future<Map<String, dynamic>> verifyPayment({
    required String orderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) {
    return _client.post<Map<String, dynamic>>(
      ApiPaths.verifyPayment,
      body: {
        'orderId': orderId,
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
  }

  /// Call when the user dismisses the Razorpay sheet, so abandoned checkouts
  /// don't linger as ghost orders.
  Future<void> discardPendingPayment(String orderId) async {
    await cancelOrder(orderId, reason: 'Payment Cancelled');
  }

  Future<Map<String, dynamic>> getOrder(String orderId) =>
      _client.get<Map<String, dynamic>>(ApiPaths.orderById(orderId));

  /// Typed single order.
  Future<OrderModel> getOrderModel(String orderId) async {
    final data = await getOrder(orderId);
    final order = data['order'];
    return OrderModel.fromApi(
      order is Map ? order.cast<String, dynamic>() : data,
    );
  }

  /// Live route for the tracking map: `GET /food/orders/:orderId/route`.
  Future<Map<String, dynamic>> getRoute(String orderId) async =>
      const <String, dynamic>{};

  /// Handover OTP the customer reads to the rider at the door.
  Future<String?> getDropOtp(String orderId) async {
    final data = await _client.get<Map<String, dynamic>>(
      '${ApiPaths.orderById(orderId)}/drop-otp',
    );
    return data['otp']?.toString();
  }

  /// `PATCH /food/orders/:orderId/ratings` — restaurantRating is required 1-5.
  Future<void> rateOrder({
    required String orderId,
    required int restaurantRating,
    int? deliveryPartnerRating,
    String? restaurantComment,
    String? deliveryPartnerComment,
    List<Map<String, dynamic>>? itemRatings,
  }) async {
    await _client.patch<dynamic>(
      '${ApiPaths.orderById(orderId)}/ratings',
      body: {
        'restaurantRating': restaurantRating,
        'deliveryPartnerRating': ?deliveryPartnerRating,
        'restaurantComment': ?restaurantComment,
        'deliveryPartnerComment': ?deliveryPartnerComment,
        if (itemRatings != null && itemRatings.isNotEmpty)
          'itemRatings': itemRatings,
      },
    );
  }

  /// `GET /food/orders` — `{ data: [...], meta: {...} }`
  Future<
    ({
      List<OrderModel> orders,
      int totalPages,
      int totalOrders,
      int? activeCount,
      int? pastCount,
    })
  >
  getOrderModels({int page = 1, int limit = 50}) async {
    final result = await getOrders(page: page, limit: limit);
    return (
      orders: result.orders.map(OrderModel.fromApi).toList(),
      totalPages: result.totalPages,
      totalOrders: result.totalOrders,
      activeCount: result.activeCount,
      pastCount: result.pastCount,
    );
  }

  Future<
    ({
      List<Map<String, dynamic>> orders,
      int totalPages,
      int totalOrders,
      int? activeCount,
      int? pastCount,
    })
  >
  getOrders({int page = 1, int limit = 50}) async {
    final data = await _client.get<dynamic>(
      ApiPaths.orders,
      query: {'page': page, 'limit': limit},
    );
    if (data is List) {
      final list = data
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      return (
        orders: list,
        totalPages: 1,
        totalOrders: list.length,
        activeCount: null,
        pastCount: null,
      );
    }
    final map = (data as Map).cast<String, dynamic>();
    final list = ((map['data'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final meta = (map['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    final totalOrders =
        (meta['total'] as num?)?.toInt() ??
        (meta['totalOrders'] as num?)?.toInt() ??
        (meta['count'] as num?)?.toInt() ??
        list.length;
    final activeCount = (meta['activeCount'] as num?)?.toInt();
    final pastCount = (meta['pastCount'] as num?)?.toInt();

    return (
      orders: list,
      totalPages: (meta['totalPages'] as num?)?.toInt() ?? 1,
      totalOrders: totalOrders,
      activeCount: activeCount,
      pastCount: pastCount,
    );
  }

  Future<void> cancelOrder(String orderId, {String? reason}) async {
    await _client.patch<dynamic>(
      '${ApiPaths.orderById(orderId)}/cancel',
      body: {'reason': ?reason},
    );
  }

  /// Cross-device cart continuity only — checkout reads the cart you send it,
  /// not this.
  Future<void> syncCart({
    required List<CartItemModel> items,
    String? restaurantId,
    String? restaurantName,
  }) async {
    // The live backend has no /food/user/cart route; syncing only produced
    // 404s.
    return;
    // ignore: dead_code
    await _client.put<dynamic>(
      ApiPaths.cart,
      body: {
        'items': items
            .map(
              (i) => {
                'itemId': i.food.id,
                'name': i.food.name,
                'price': i.food.price,
                'quantity': i.quantity,
                'restaurantId': i.food.restaurantId,
              },
            )
            .toList(),
        'restaurantId': ?restaurantId,
        'restaurantName': ?restaurantName,
      },
    );
  }
}
