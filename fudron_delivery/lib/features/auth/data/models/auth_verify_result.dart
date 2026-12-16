import 'delivery_partner.dart';

/// The 3-branch payload returned by `POST /food/auth/delivery/verify-otp`.
class AuthVerifyResult {
  const AuthVerifyResult({
    required this.needsRegistration,
    required this.pendingApproval,
    required this.isRejected,
    this.phone,
    this.rejectionReason,
    this.message,
    this.partnerId,
    this.rejectedAt,
    this.rejectedSnapshot,
    this.accessToken,
    this.refreshToken,
    this.user,
  });

  final bool needsRegistration;
  final bool pendingApproval;
  final bool isRejected;
  final String? phone;
  final String? rejectionReason;
  final String? message;

  /// Rejected partners only: sent back as `partnerId` to
  /// `validate-documents-public` so the rider's own old PAN/Aadhaar/DL pass.
  final String? partnerId;
  final DateTime? rejectedAt;

  final Map<String, dynamic>? rejectedSnapshot;

  final String? accessToken;
  final String? refreshToken;
  final DeliveryPartner? user;

  bool get isLoggedIn => accessToken != null && accessToken!.isNotEmpty;

  factory AuthVerifyResult.fromJson(Map<String, dynamic> json) {
    return AuthVerifyResult(
      needsRegistration: json['needsRegistration'] == true,
      pendingApproval: json['pendingApproval'] == true,
      isRejected: json['isRejected'] == true,
      phone: json['phone'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      message: json['message']?.toString(),
      partnerId: _nonEmpty(json['partnerId']),
      rejectedAt: DateTime.tryParse(
        json['rejectedAt']?.toString() ?? '',
      )?.toLocal(),
      rejectedSnapshot: _snapshot(json['rejectedSubmission']),
      accessToken: json['accessToken'] as String?,
      refreshToken: json['refreshToken'] as String?,
      user: json['user'] != null
          ? DeliveryPartner.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  static String? _nonEmpty(dynamic v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  /// `rejectedSubmission` is null when the server found no submission.
  static Map<String, dynamic>? _snapshot(dynamic submission) {
    if (submission is! Map) return null;
    final snap = submission['snapshot'];
    return snap is Map ? Map<String, dynamic>.from(snap) : null;
  }
}
