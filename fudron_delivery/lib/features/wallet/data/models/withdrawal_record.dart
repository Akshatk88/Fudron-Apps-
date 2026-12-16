/// One withdrawal request from `GET /food/delivery/wallet?type=withdrawal`.
class WithdrawalRecord {
  const WithdrawalRecord({
    required this.id,
    required this.amount,
    required this.status,
    this.date,
    this.processedAt,
    this.rejectionReason = '',
    this.paymentProof = '',
    this.description = '',
  });

  final String id;
  final double amount;

  /// `Pending`, `Completed` (admin approved) or `Rejected`.
  final String status;
  final DateTime? date;
  final DateTime? processedAt;

  /// Empty unless rejected.
  final String rejectionReason;

  /// Image the admin attached when approving (bank / UPI screenshot), absolute
  /// or a server-relative path such as `/uploads/...`.
  final String paymentProof;
  final String description;

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get hasPaymentProof => paymentProof.isNotEmpty;

  static DateTime? _date(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  static String _str(dynamic v) => v?.toString().trim() ?? '';

  factory WithdrawalRecord.fromJson(Map<String, dynamic> json) {
    return WithdrawalRecord(
      id: _str(json['id'] ?? json['_id']),
      amount: double.tryParse('${json['amount']}') ?? 0,
      status: _str(json['status']),
      date: _date(json['date'] ?? json['createdAt']),
      processedAt: _date(json['processedAt']),
      rejectionReason: _str(json['rejectionReason']),
      paymentProof: _str(json['paymentProof']),
      description: _str(json['description']),
    );
  }

  /// [data] is the response's `data`: `{ wallet: { transactions: [...] } }`.
  static List<WithdrawalRecord> listFromWalletData(Map<String, dynamic> data) {
    final wallet = data['wallet'] is Map ? data['wallet'] as Map : data;
    final list = wallet['transactions'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => WithdrawalRecord.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }
}
