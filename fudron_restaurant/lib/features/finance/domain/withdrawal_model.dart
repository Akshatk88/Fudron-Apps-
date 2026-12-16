import 'package:food_user_application/core/utils/mongo_id.dart';
import 'package:food_user_application/config/constants/app_constants.dart';

class WithdrawalModel {
  WithdrawalModel({
    required this.id,
    required this.amount,
    required this.status,
    required this.rejectionReason,
    required this.createdAt,
    this.paymentProof = '',
  });

  factory WithdrawalModel.fromJson(Map<String, dynamic> json) {
    num? asNum(dynamic v) => v is num ? v : num.tryParse((v ?? '').toString());
    final proof = json['paymentProof'];
    return WithdrawalModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      amount: asNum(json['amount'])?.toDouble() ?? 0,
      status: (json['status'] ?? 'pending').toString(),
      rejectionReason: (json['rejectionReason'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          timeFromMongoId((json['_id'] ?? json['id'] ?? '').toString()),
      // A plain URL string (often a relative /uploads/... path); "" until the
      // admin approves with a proof image.
      paymentProof: AppConstants.resolveMediaUrl(
        proof is String ? proof : null,
      ),
    );
  }

  final String id;
  final double amount;
  final String status; // pending | approved | rejected
  final String rejectionReason;

  /// Null when the server sent no usable date.
  final DateTime? createdAt;

  /// Absolute URL of the admin's payment-proof image; empty when none.
  final String paymentProof;
}
