class FinanceOrderRow {
  FinanceOrderRow({
    required this.orderId,
    required this.orderTotal,
    required this.totalAmount,
    required this.payout,
    required this.commission,
    required this.paymentMethod,
    required this.orderStatus,
    required this.status,
    required this.createdAt,
    this.gstOnPayout = 0,
  });

  factory FinanceOrderRow.fromJson(Map<String, dynamic> json) {
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    // `breakdown` is the server's buildRestaurantEarningBreakdown.
    final breakdown = json['breakdown'] is Map
        ? Map<String, dynamic>.from(json['breakdown'] as Map)
        : const <String, dynamic>{};
    final gst = breakdown['isRetroactiveGstDisplay'] == true
        ? 0.0
        : asNum(breakdown['gstOnPayout'])?.toDouble() ?? 0;
    return FinanceOrderRow(
      gstOnPayout: gst,
      orderId: (json['orderId'] ?? '').toString(),
      orderTotal: asNum(json['orderTotal'])?.toDouble() ?? 0,
      totalAmount: asNum(json['totalAmount'])?.toDouble() ?? 0,
      payout: asNum(json['payout'])?.toDouble() ?? 0,
      commission: asNum(json['commission'])?.toDouble() ?? 0,
      paymentMethod: (json['paymentMethod'] ?? '').toString(),
      orderStatus: (json['orderStatus'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  final String orderId;
  final double orderTotal;
  final double totalAmount;
  final double payout;
  final double commission;
  final String paymentMethod;
  final String orderStatus;
  final String status;
  final DateTime createdAt;

  /// GST on payout actually deducted from [payout] for this order.
  final double gstOnPayout;
}

class FinanceModel {
  FinanceModel({
    required this.restaurantName,
    required this.restaurantDisplayId,
    required this.subscriptionDueAmount,
    required this.subscriptionStatus,
    required this.lockedAmount,
    required this.lockedMonths,
    required this.openInvoices,
    required this.totalEarnings,
    required this.totalWithdrawn,
    required this.withdrawableBalance,
    required this.netAvailable,
    required this.totalOrders,
    required this.invoiceCount,
    required this.invoiceSubtotal,
    required this.invoiceTaxes,
    required this.invoiceGross,
    required this.orders,
    this.adDeductions = 0,
    this.pendingPayout = 0,
    this.referralEarnings = 0,
  });

  factory FinanceModel.fromJson(Map<String, dynamic> json) {
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());

    // `is Map` checks: a populated id string or null must not throw.
    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    final restaurant = asMap(json['restaurant']);
    final subscription = asMap(json['subscription']);
    final wallet = asMap(json['wallet']);
    final invoiceSummary = asMap(json['invoiceSummary']);
    final earnings = json['earnings'] is Map
        ? Map<String, dynamic>.from(json['earnings'] as Map)
        : const <String, dynamic>{};
    final cycle = json['currentCycle'] is Map
        ? Map<String, dynamic>.from(json['currentCycle'] as Map)
        : const <String, dynamic>{};
    dynamic pick(String key, Map<String, dynamic> primary, String walletKey) =>
        primary[key] ?? wallet[walletKey];
    final rawOrders = cycle['orders'] ?? wallet['orders'];
    final orders = (rawOrders is List ? rawOrders : const [])
        .whereType<Map>()
        .map((e) => FinanceOrderRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final totalOrders = cycle['totalOrders'] ?? wallet['totalOrders'];
    final available = asNum(
      pick('availableBalance', earnings, 'withdrawableBalance'),
    )?.toDouble();

    return FinanceModel(
      restaurantName: (restaurant['name'] ?? '').toString(),
      restaurantDisplayId: (restaurant['restaurantId'] ?? '').toString(),
      subscriptionDueAmount:
          asNum(restaurant['subscriptionDueAmount'])?.toDouble() ?? 0,
      subscriptionStatus: (restaurant['subscriptionStatus'] ?? '').toString(),
      lockedAmount: asNum(subscription['lockedAmount'])?.toDouble() ?? 0,
      lockedMonths: (subscription['lockedMonths'] ?? '').toString(),
      openInvoices: (subscription['openInvoices'] is num)
          ? (subscription['openInvoices'] as num).toInt()
          : 0,
      totalEarnings:
          asNum(pick('totalEarnings', earnings, 'totalEarnings'))?.toDouble() ??
          0,
      // The server reports pending withdrawals as the cycle's `totalWithdrawn`.
      totalWithdrawn:
          asNum(pick('totalWithdrawn', cycle, 'totalWithdrawn'))?.toDouble() ??
          0,
      withdrawableBalance: available ?? 0,
      netAvailable:
          asNum(pick('netBalance', earnings, 'netAvailable'))?.toDouble() ??
          available ??
          0,
      totalOrders: totalOrders is num ? totalOrders.toInt() : orders.length,
      invoiceCount: (invoiceSummary['count'] is num)
          ? (invoiceSummary['count'] as num).toInt()
          : 0,
      invoiceSubtotal: asNum(invoiceSummary['subtotal'])?.toDouble() ?? 0,
      invoiceTaxes: asNum(invoiceSummary['taxes'])?.toDouble() ?? 0,
      invoiceGross: asNum(invoiceSummary['gross'])?.toDouble() ?? 0,
      orders: orders,
      adDeductions: asNum(earnings['adDeductions'])?.toDouble() ?? 0,
      pendingPayout: asNum(earnings['pendingPayout'])?.toDouble() ?? 0,
      referralEarnings: asNum(earnings['referralEarnings'])?.toDouble() ?? 0,
    );
  }

  final String restaurantName;
  final String restaurantDisplayId;
  final double subscriptionDueAmount;
  final String subscriptionStatus;
  final double lockedAmount;
  final String lockedMonths;
  final int openInvoices;
  final double totalEarnings;
  final double totalWithdrawn;
  final double withdrawableBalance;
  final double netAvailable;
  final int totalOrders;
  final int invoiceCount;
  final double invoiceSubtotal;
  final double invoiceTaxes;
  final double invoiceGross;
  final List<FinanceOrderRow> orders;

  /// `earnings.adDeductions`: outstanding advertisement charges taken off the
  /// balance (negative = ad charge refunds credited back).
  final double adDeductions;

  /// `earnings.pendingPayout`: unsettled delivered-order earnings.
  final double pendingPayout;

  /// `earnings.referralEarnings`: referral balance.
  final double referralEarnings;

  /// GST on payout deducted across this cycle's orders.
  double get cycleGstOnPayout =>
      orders.fold(0.0, (sum, o) => sum + o.gstOnPayout);
}
