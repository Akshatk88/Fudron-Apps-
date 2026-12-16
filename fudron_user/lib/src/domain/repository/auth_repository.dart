import '../../core/network/api_response.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/user_model.dart';

/// Phone-first authentication, matching what the backend actually exposes.
abstract class AuthRepository {
  /// Sends an OTP.
  Future<ApiResponse<String?>> requestOtp(String phone);

  /// Verifies the OTP, persists the token pair, and returns the session.
  Future<ApiResponse<AuthSession>> verifyOtp({
    required String phone,
    required String otp,
    String? name,
    String? referralCode,
    String? fcmToken,
  });

  /// Current user for the stored token, or an error if there's no session.
  Future<ApiResponse<UserModel>> getProfile();

  Future<ApiResponse<UserModel>> updateProfile({
    String? name,
    String? email,
    String? gender,
    String? dateOfBirth,
    String? anniversary,
  });

  /// Restores a session on cold start.
  Future<ApiResponse<UserModel?>> restoreSession();

  /// Clears the session locally and, best-effort, server-side.
  Future<ApiResponse<void>> logout({String? fcmToken});

  /// Permanently deletes the account server-side, then clears the local
  /// session.
  Future<ApiResponse<void>> deleteAccount();

  Future<bool> get hasSession;
}
