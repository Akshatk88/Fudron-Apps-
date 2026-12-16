import '../utils/localizations.dart';

/// Typed failures surfaced to the presentation layer.
abstract class Failure implements Exception {
  final String? _message;
  const Failure(this._message);

  String get message => _message ?? defaultMessage;

  /// Localized fallback shown when no specific message was supplied.
  String get defaultMessage;

  @override
  String toString() => '$runtimeType: $message';
}

class ServerFailure extends Failure {
  /// HTTP status, when the server produced one.
  final int? statusCode;
  const ServerFailure([super.message, this.statusCode]);

  @override
  String get defaultMessage => appL10n.errSomethingWentWrongTryAgain;
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message]);

  @override
  String get defaultMessage => appL10n.errNoInternetConnection;
}

class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message]);

  @override
  String get defaultMessage => appL10n.errRequestTimedOut;
}

/// 401/403 — token missing, expired beyond refresh, or role rejected.
class AuthFailure extends Failure {
  const AuthFailure([super.message]);

  @override
  String get defaultMessage => appL10n.errSessionExpired;
}

/// 400/422 — backend validation rejected the payload.
class ValidationFailure extends Failure {
  /// Field-level errors when the backend supplies them.
  final Map<String, String> fieldErrors;
  const ValidationFailure([super.message, this.fieldErrors = const {}]);

  @override
  String get defaultMessage => appL10n.errCheckDetailsTryAgain;
}

/// 429 — rate limited (the OTP routes are stricter).
class RateLimitFailure extends Failure {
  const RateLimitFailure([super.message]);

  @override
  String get defaultMessage => appL10n.errTooManyAttempts;
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message]);

  @override
  String get defaultMessage => appL10n.errNotFound;
}
