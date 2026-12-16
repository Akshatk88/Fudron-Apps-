import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';

/// Thin wrapper around the raw `/food/auth/restaurant/*` +
/// `/food/restaurant/current` endpoints.
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  /// A `null` / non-object `data` (e.g. `sendResponse(..., data = null)`)
  /// becomes an empty map instead of a cast TypeError.
  static Map<String, dynamic> _asMap(dynamic data) =>
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

  Future<Map<String, dynamic>> requestOtp(String phone) async {
    final response = await _dio.post(
      '/food/auth/restaurant/request-otp',
      data: {'phone': phone},
    );
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otp,
    String? fcmToken,
    String platform = 'mobile',
  }) async {
    final response = await _dio.post(
      '/food/auth/restaurant/verify-otp',
      data: {
        'phone': phone,
        'otp': otp,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        'platform': platform,
      },
    );
    return _asMap(response.data);
  }

  /// `POST /food/auth/restaurant/firebase-login` — the Firebase ID token from
  /// Firebase Phone Authentication instead of our OTP.
  Future<Map<String, dynamic>> firebaseLogin({
    required String idToken,
    String? fcmToken,
    String platform = 'mobile',
  }) async {
    final response = await _dio.post(
      '/food/auth/restaurant/firebase-login',
      data: {
        'idToken': idToken,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        'platform': platform,
      },
    );
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> getCurrentRestaurant() async {
    final response = await _dio.get('/food/restaurant/current');
    return _asMap(response.data);
  }

  /// The server's logout DTO takes `fcmToken` as an optional *string* — a JSON
  /// `null` fails validation (400), so absent values are left out entirely.
  Future<void> logout({String? refreshToken, String? fcmToken}) async {
    await _dio.post(
      '/food/auth/logout',
      data: {
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refreshToken': refreshToken,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        'platform': 'mobile',
      },
    );
  }

  /// `DELETE /food/restaurant/delete-account` (soft delete; the server also
  /// drops the account's refresh tokens).
  Future<void> deleteAccount() async {
    await _dio.delete('/food/restaurant/delete-account');
  }
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(dioProvider));
});
