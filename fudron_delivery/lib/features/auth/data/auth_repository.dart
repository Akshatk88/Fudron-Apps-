import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import 'models/auth_verify_result.dart';
import 'models/delivery_partner.dart';

class AuthRepository {
  AuthRepository(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<Result<String, AppError>> requestOtp(String phone) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.requestOtp,
        data: {'phone': phone},
      );
      return Result.success(
        res.data['message'] as String? ?? 'OTP sent successfully',
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  Future<Result<AuthVerifyResult, AppError>> verifyOtp({
    required String phone,
    required String otp,
    String? fcmToken,
  }) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.verifyOtp,
        data: {
          'phone': phone,
          'otp': otp,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
          'platform': 'mobile',
        },
      );
      final data = res.data['data'] as Map<String, dynamic>;
      final result = AuthVerifyResult.fromJson(data);
      if (result.isLoggedIn) {
        await _tokenStorage.saveTokens(
          accessToken: result.accessToken!,
          refreshToken: result.refreshToken!,
        );
      }
      return Result.success(result);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  /// `POST /food/auth/delivery/firebase-login` — the Firebase ID token from
  /// Firebase Phone Authentication instead of our OTP.
  Future<Result<AuthVerifyResult, AppError>> firebaseLogin({
    required String idToken,
    String? fcmToken,
  }) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.firebaseLogin,
        data: {
          'idToken': idToken,
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
          'platform': 'mobile',
        },
      );
      final data = res.data['data'] as Map<String, dynamic>;
      final result = AuthVerifyResult.fromJson(data);
      if (result.isLoggedIn) {
        await _tokenStorage.saveTokens(
          accessToken: result.accessToken!,
          refreshToken: result.refreshToken!,
        );
      }
      return Result.success(result);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  Future<Result<DeliveryPartner, AppError>> getMe() async {
    try {
      final res = await _dio.get(ApiEndpoints.me);
      final data = res.data['data'] as Map<String, dynamic>;
      final userJson = (data['user'] ?? data) as Map<String, dynamic>;
      return Result.success(DeliveryPartner.fromJson(userJson));
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  /// Success is the HTTP 2xx itself.
  Future<Result<void, AppError>> register(FormData formData) async {
    try {
      await _dio.post(
        ApiEndpoints.register,
        data: formData,
        options: Options(sendTimeout: const Duration(minutes: 2)),
      );
      return const Result.success(null);
    } on DioException catch (e) {
      final error = _mapError(e);
      final body = e.response?.data;
      // 409 `{ message, errors: { panNumber: "..." } }` for a PAN / Aadhaar /
      // DL already used by another partner.
      final fieldErrors = body is Map ? body['errors'] : null;
      if (e.response?.statusCode == 409 && fieldErrors is Map) {
        return Result.failure(
          RegistrationError(error.message, {
            for (final entry in fieldErrors.entries)
              if (entry.value != null)
                entry.key.toString(): entry.value.toString(),
          }),
        );
      }
      return Result.failure(error);
    }
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    try {
      await _dio.post(
        ApiEndpoints.logout,
        data: {'refreshToken': ?refreshToken},
      );
    } catch (_) {
      // Ignore network errors on logout — tokens are cleared locally
      // regardless.
    }
    await _tokenStorage.clear();
  }

  AppError _mapError(DioException e) {
    final responseData = e.response?.data;
    final message = responseData is Map<String, dynamic>
        ? (responseData['message'] as String? ??
              responseData['error'] as String? ??
              e.message ??
              'Something went wrong')
        : (e.message ?? 'Something went wrong');
    return NetworkError(message);
  }
}

/// A refused registration with per-field messages (keys are the form field
/// names: `drivingLicenseNumber`, `panNumber`, `aadharNumber`).
class RegistrationError extends NetworkError {
  RegistrationError(super.message, this.fieldErrors);
  final Map<String, String> fieldErrors;
}

/// Fresh `/auth/me`, or null when it fails.
final freshPartnerProvider = FutureProvider.autoDispose<DeliveryPartner?>(
  (ref) async => (await ref.read(authRepositoryProvider).getMe()).when(
    success: (user) => user,
    failure: (_) => null,
  ),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.read(dioProvider), ref.read(tokenStorageProvider));
});
