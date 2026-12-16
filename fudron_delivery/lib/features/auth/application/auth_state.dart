import '../data/models/delivery_partner.dart';

sealed class AuthState {
  const AuthState();
}

/// Initial state before the startup `/auth/me` check has run.
class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// `submissionType` values `POST /food/delivery/register` accepts.
abstract final class SubmissionType {
  static const initial = 'initial';

  /// Rejected rider keeps the previous application; document photos not
  /// re-uploaded are reused by the server from the rejected submission.
  static const editExisting = 'edit_existing';

  /// Rejected rider starts blank; every document is required again.
  static const newOnboarding = 'new_onboarding';
}

class AuthNeedsRegistration extends AuthState {
  const AuthNeedsRegistration(
    this.phone, {
    this.submissionType = SubmissionType.initial,
    this.partnerId,
    this.prefill,
    this.rejection,
  });
  final String phone;

  /// One of [SubmissionType].
  final String submissionType;

  /// Re-applying only: the rejected partner's id.
  final String? partnerId;

  /// Edit existing only: `rejectedSubmission.snapshot` from verify-otp.
  final Map<String, dynamic>? prefill;

  /// Re-applying only: the rejected screen to go back to.
  final AuthPendingApproval? rejection;

  /// A rejected rider applying again.
  bool get isReapply => submissionType != SubmissionType.initial;
}

/// Partner exists but `status` isn't `approved` yet.
class AuthPendingApproval extends AuthState {
  const AuthPendingApproval({
    required this.isRejected,
    this.rejectionReason,
    this.message,
    this.phone,
    this.partnerId,
    this.rejectedAt,
    this.rejectedSnapshot,
  });
  final bool isRejected;
  final String? rejectionReason;

  /// The server's own text from verify-otp (shown verbatim, as on the web).
  final String? message;

  /// The number that logged in — needed to re-apply after a rejection.
  final String? phone;

  /// Rejected only (from verify-otp): see [AuthNeedsRegistration].
  final String? partnerId;
  final DateTime? rejectedAt;
  final Map<String, dynamic>? rejectedSnapshot;
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final DeliveryPartner user;
}

class AuthFailure extends AuthState {
  const AuthFailure(this.message);
  final String message;
}
