double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String? _nonEmpty(dynamic value) {
  final s = value?.toString();
  return (s == null || s.isEmpty) ? null : s;
}

/// The door-collection QR from `POST /orders/:id/collect/qr` (also the `qr`
/// block of `GET /orders/:id/payment-status`).
class CollectQr {
  const CollectQr({
    required this.kind,
    required this.amount,
    required this.status,
    this.qrId,
    this.paymentLinkId,
    this.imageUrl,
    this.shortUrl,
    this.expiresAt,
  });

  final String kind;
  final String? qrId;
  final String? paymentLinkId;
  final String? imageUrl;
  final String? shortUrl;
  final double amount;
  final DateTime? expiresAt;

  /// `created` (open), `expired`, `paid`.
  final String status;

  bool get isLink => imageUrl == null && shortUrl != null;
  bool get isPaid => status == 'paid';

  bool get isExpired {
    if (const {'expired', 'closed', 'cancelled', 'canceled'}.contains(status)) {
      return true;
    }
    final at = expiresAt;
    return at != null && !at.isAfter(DateTime.now());
  }

  factory CollectQr.fromJson(
    Map<String, dynamic> json, {
    double? fallbackAmount,
  }) {
    final expires = _nonEmpty(json['expiresAt']);
    final shortUrl = _nonEmpty(json['shortUrl']);
    var imageUrl = _nonEmpty(json['imageUrl']);
    if (imageUrl != null && imageUrl == shortUrl) imageUrl = null;
    final amount = _toDouble(json['amount']);
    return CollectQr(
      kind:
          json['kind']?.toString() ??
          (imageUrl == null && shortUrl != null ? 'link' : 'qr'),
      qrId: _nonEmpty(json['qrId']),
      paymentLinkId: _nonEmpty(json['paymentLinkId']),
      imageUrl: imageUrl,
      shortUrl: shortUrl,
      amount: amount > 0 ? amount : (fallbackAmount ?? 0),
      expiresAt: expires == null ? null : DateTime.tryParse(expires)?.toLocal(),
      status: json['status']?.toString() ?? 'created',
    );
  }
}

/// `GET /orders/:id/payment-status` → `{ payment: { method, status, amountDue,
/// qr: {...} }, pricingTotal, ... }`.
class CollectPaymentStatus {
  const CollectPaymentStatus({
    required this.paid,
    required this.method,
    required this.amount,
    this.qr,
  });

  final bool paid;
  final String method;
  final double amount;
  final CollectQr? qr;

  bool get paidByQr => paid && method == 'razorpay_qr';

  factory CollectPaymentStatus.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'];
    final status =
        json['status']?.toString() ??
        (payment is Map ? payment['status']?.toString() : null);
    final rawQr = json['qr'] ?? (payment is Map ? payment['qr'] : null);
    var amount = _toDouble(json['amount']);
    if (amount <= 0 && payment is Map) amount = _toDouble(payment['amountDue']);
    if (amount <= 0) amount = _toDouble(json['pricingTotal']);
    return CollectPaymentStatus(
      paid: json['paid'] as bool? ?? status == 'paid',
      method:
          json['method']?.toString() ??
          (payment is Map ? payment['method']?.toString() ?? '' : ''),
      amount: amount,
      qr: rawQr is Map
          ? CollectQr.fromJson(
              Map<String, dynamic>.from(rawQr),
              fallbackAmount: amount,
            )
          : null,
    );
  }
}
