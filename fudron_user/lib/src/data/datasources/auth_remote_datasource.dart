import 'package:dio/dio.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../models/auth_session.dart';
import '../models/user_model.dart';

/// Thin transport layer for `/food/auth` and the profile half of `/food/user`.
class AuthRemoteDataSource {
  final ApiClient _client;

  const AuthRemoteDataSource(this._client);

  /// `POST /food/auth/user/request-otp` — phone is digits only, 8–15 chars.
  Future<String?> requestOtp(String phone) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiPaths.requestOtp,
      body: {'phone': phone},
      auth: false,
    );
    return data['otp']?.toString();
  }

  /// `POST /food/auth/user/verify-otp` — creates the account if it's new.
  Future<AuthSession> verifyOtp({
    required String phone,
    required String otp,
    String? name,
    String? referralCode,
    String? fcmToken,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiPaths.verifyOtp,
      body: {
        'phone': phone,
        'otp': otp,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (referralCode != null && referralCode.isNotEmpty)
          'ref': referralCode,
        if (fcmToken != null && fcmToken.isNotEmpty) ...{
          'fcmToken': fcmToken,
          'platform': 'mobile',
        },
      },
      auth: false,
    );
    return AuthSession.fromJson(data);
  }

  /// `GET /food/user/profile` → `{ user }`
  Future<UserModel> getProfile() async {
    final data = await _client.get<Map<String, dynamic>>(ApiPaths.profile);
    return UserModel.fromJson((data['user'] as Map).cast<String, dynamic>());
  }

  /// `PATCH /food/user/profile` — every field optional.
  Future<UserModel> updateProfile(Map<String, dynamic> payload) async {
    final data = await _client.patch<Map<String, dynamic>>(
      ApiPaths.profile,
      body: payload,
    );
    return UserModel.fromJson((data['user'] as Map).cast<String, dynamic>());
  }

  /// `POST /food/user/profile/profile-image` — multipart, field name `file`.
  Future<String> uploadProfileImage(String filePath) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    final data = await _client.post<Map<String, dynamic>>(
      ApiPaths.profileImage,
      body: form,
    );
    final url =
        (data['profileImage'] ??
                (data['user'] is Map
                    ? (data['user'] as Map)['profileImage']
                    : null))
            ?.toString();
    if (url == null || url.isEmpty) {
      throw StateError('Upload succeeded but returned no image URL');
    }
    return ApiConfig.resolveMedia(url);
  }

  /// `DELETE /food/user/profile` — permanently deletes the account.
  Future<void> deleteAccount() async {
    await _client.delete<dynamic>(ApiPaths.profile);
  }

  /// `POST /food/auth/logout` — invalidates the refresh token server-side and
  /// unregisters the push token.
  Future<void> logout({String? refreshToken, String? fcmToken}) async {
    await _client.post<dynamic>(
      ApiPaths.logout,
      body: {
        'refreshToken': ?refreshToken,
        if (fcmToken != null && fcmToken.isNotEmpty) ...{
          'fcmToken': fcmToken,
          'platform': 'mobile',
        },
      },
    );
  }
}
