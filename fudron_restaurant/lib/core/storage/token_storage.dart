import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/constants/app_constants.dart';

/// Secure-storage wrapper for the restaurant partner's session.
class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _restaurantIdKey = 'restaurant_id';
  static const _restaurantStatusKey = 'restaurant_status';
  static const _hasSeenOnboardingKey = 'has_seen_onboarding';
  static const _hasSeenBatteryPromptKey = 'has_seen_battery_prompt';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    await _mirrorForOverlay(accessToken);
  }

  Future<String?> get accessToken async {
    final token = await _storage.read(key: _accessTokenKey);
    // Keeps the overlay copy current for sessions saved by older builds.
    if (token != null && token.isNotEmpty) await _mirrorForOverlay(token);
    return token;
  }

  /// Copies for the native new-order overlay (OverlayOrderDetails.kt), which
  /// runs without the Flutter engine and can't read the encrypted store.
  static const _overlayTokenKey = 'overlay_access_token';
  static const _overlayBaseKey = 'overlay_api_base';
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

  Future<String?> get refreshToken => _storage.read(key: _refreshTokenKey);

  Future<void> saveRestaurantSnapshot({
    required String id,
    required String status,
  }) async {
    await _storage.write(key: _restaurantIdKey, value: id);
    await _storage.write(key: _restaurantStatusKey, value: status);
  }

  Future<String?> get restaurantId => _storage.read(key: _restaurantIdKey);

  Future<String?> get restaurantStatus =>
      _storage.read(key: _restaurantStatusKey);

  Future<void> setHasSeenOnboarding() =>
      _storage.write(key: _hasSeenOnboardingKey, value: 'true');

  Future<bool> get hasSeenOnboarding async {
    final value = await _storage.read(key: _hasSeenOnboardingKey);
    return value == 'true';
  }

  Future<void> setHasSeenBatteryPrompt() =>
      _storage.write(key: _hasSeenBatteryPromptKey, value: 'true');

  Future<bool> get hasSeenBatteryPrompt async {
    final value = await _storage.read(key: _hasSeenBatteryPromptKey);
    return value == 'true';
  }

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _restaurantIdKey);
    await _storage.delete(key: _restaurantStatusKey);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_overlayTokenKey);
    } catch (_) {}
    _mirrored = null;
  }
}
