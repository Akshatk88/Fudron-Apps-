import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Wraps [FlutterSecureStorage] for persisting auth tokens across app restarts.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _fcmTokenKey = 'fcm_token';

  /// Copies for the native new-order overlay (OverlayOrderDetails.kt), which
  /// runs without the Flutter engine and can't read the encrypted store.
  static const _overlayTokenKey = 'overlay_access_token';
  static const _overlayBaseKey = 'overlay_api_base';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    await _mirrorForOverlay(accessToken);
  }

  Future<String?> getAccessToken() async {
    final token = await _storage.read(key: _accessTokenKey);
    // Keeps the overlay copy current for sessions saved by older builds.
    if (token != null && token.isNotEmpty) await _mirrorForOverlay(token);
    return token;
  }

  Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<void> saveFcmToken(String token) =>
      _storage.write(key: _fcmTokenKey, value: token);

  Future<String?> getFcmToken() => _storage.read(key: _fcmTokenKey);

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_overlayTokenKey);
    } catch (_) {}
  }

  Future<bool> hasAccessToken() async =>
      (await getAccessToken())?.isNotEmpty ?? false;

  String? _mirrored;

  Future<void> _mirrorForOverlay(String accessToken) async {
    if (_mirrored == accessToken) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_overlayTokenKey, accessToken);
      await prefs.setString(_overlayBaseKey, AppConstants.baseUrl);
      _mirrored = accessToken;
    } catch (_) {
      // The overlay falls back to its plain text; nothing else depends on it.
    }
  }
}

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
