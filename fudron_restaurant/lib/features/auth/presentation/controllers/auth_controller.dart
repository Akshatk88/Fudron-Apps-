import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/core/providers/core_providers.dart';
import 'package:food_user_application/core/providers/session_reset.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/features/auth/data/auth_api.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';

const _pendingApprovalDefaultMessage =
    'Your restaurant registration is pending approval.';
const _rejectedDefaultMessage =
    'Your restaurant registration has been rejected. Please contact support.';

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final session = ref.watch(authSessionProvider);
    session.addListener(_onSessionExpired);
    ref.onDispose(() => session.removeListener(_onSessionExpired));
    return const AuthInitial();
  }

  void _onSessionExpired() {
    resetSessionScopedProviders(ref);
    state = const AuthLoggedOut();
  }

  AuthApi get _api => ref.read(authApiProvider);

  /// Called once at app start (from the splash screen) to resolve whether a
  /// stored session is still valid.
  Future<void> checkSession() async {
    final tokenStorage = ref.read(tokenStorageProvider);
    final token = await tokenStorage.accessToken;
    if (token == null || token.isEmpty) {
      state = const AuthLoggedOut();
      return;
    }
    try {
      await _loadCurrentRestaurantAndSetState();
    } catch (_) {
      await tokenStorage.clear();
      state = const AuthLoggedOut();
    }
  }

  Future<void> requestOtp(String phone) async {
    await _api.requestOtp(phone);
    state = AuthOtpSent(phone);
  }

  Future<void> verifyOtp({required String phone, required String otp}) =>
      _login(
        phone: phone,
        call: (fcmToken) =>
            _api.verifyOtp(phone: phone, otp: otp, fcmToken: fcmToken),
      );

  /// Firebase Phone Authentication: [idToken] is the Firebase ID token of the
  /// verified number.
  Future<void> firebaseLogin({
    required String phone,
    required String idToken,
  }) => _login(
    phone: phone,
    call: (fcmToken) =>
        _api.firebaseLogin(idToken: idToken, fcmToken: fcmToken),
  );

  Future<void> _login({
    required String phone,
    required Future<Map<String, dynamic>> Function(String? fcmToken) call,
  }) async {
    String? fcmToken;
    try {
      fcmToken = await ref.read(fcmServiceProvider).currentToken();
    } catch (_) {
      fcmToken = null;
    }

    Map<String, dynamic> result;
    try {
      result = await call(fcmToken);
    } on DioException catch (e) {
      final message = e.error is ApiException
          ? (e.error as ApiException).message
          : (e.message ?? 'OTP verification failed');
      final lower = message.toLowerCase();
      if (lower.contains('pending approval')) {
        state = AuthPendingApproval(message);
        return;
      }
      if (lower.contains('rejected')) {
        state = AuthRejected(message);
        return;
      }
      rethrow;
    }

    if (result['isRejected'] == true) {
      final reason = (result['rejectionReason'] ?? '').toString().trim();
      final verifiedPhone = (result['phone'] ?? '').toString().trim();
      final token = (result['registrationToken'] ?? '').toString().trim();
      state = AuthRejected(
        reason.isNotEmpty ? reason : _rejectedDefaultMessage,
        phone: verifiedPhone.isNotEmpty ? verifiedPhone : phone,
        registrationToken: token.isNotEmpty ? token : null,
      );
      return;
    }

    if (result['needsRegistration'] == true) {
      final verifiedPhone = result['phone']?.toString();
      final token = result['registrationToken']?.toString();
      state = AuthNeedsRegistration(
        verifiedPhone != null && verifiedPhone.isNotEmpty
            ? verifiedPhone
            : phone,
        registrationToken: token != null && token.isNotEmpty ? token : null,
        resumeStep: int.tryParse('${result['resumeStep']}'),
      );
      return;
    }

    final accessToken = result['accessToken']?.toString();
    final refreshToken = result['refreshToken']?.toString();
    if (accessToken == null || refreshToken == null) {
      throw ApiException('Unexpected response from server. Please try again.');
    }
    await ref
        .read(tokenStorageProvider)
        .saveTokens(accessToken: accessToken, refreshToken: refreshToken);

    await _loadCurrentRestaurantAndSetState();
    final fcm = ref.read(fcmServiceProvider);
    await fcm.requestPermission();
    await fcm.saveTokenToServer();
  }

  Future<void> refreshRestaurantProfile() =>
      _loadCurrentRestaurantAndSetState();

  Future<void> _loadCurrentRestaurantAndSetState() async {
    final json = await _api.getCurrentRestaurant();
    final raw = json['restaurant'] is Map ? json['restaurant'] as Map : json;
    if (raw.isEmpty) {
      throw ApiException('Unexpected response from server. Please try again.');
    }
    final restaurant = RestaurantModel.fromJson(Map<String, dynamic>.from(raw));

    await ref
        .read(tokenStorageProvider)
        .saveRestaurantSnapshot(id: restaurant.id, status: restaurant.status);

    if (restaurant.hasPanelAccess) {
      resetSessionScopedProviders(ref);
      await ref.read(fcmServiceProvider).initForegroundHandling();
      state = AuthAuthenticated(restaurant);
    } else if (restaurant.isRejected) {
      state = AuthRejected(
        restaurant.rejectionReason.isNotEmpty
            ? restaurant.rejectionReason
            : _rejectedDefaultMessage,
      );
    } else {
      state = const AuthPendingApproval(_pendingApprovalDefaultMessage);
    }
  }

  Future<void> logout() async {
    final tokenStorage = ref.read(tokenStorageProvider);
    final refreshToken = await tokenStorage.refreshToken;
    try {
      await ref.read(fcmServiceProvider).removeTokenFromServer();
      await _api.logout(refreshToken: refreshToken);
    } catch (_) {
      // Best-effort — always clear local state regardless.
    }
    await tokenStorage.clear();
    resetSessionScopedProviders(ref);
    state = const AuthLoggedOut();
  }

  /// Deletes the account.
  Future<void> deleteAccount() async {
    await _api.deleteAccount();

    // Deleted: the server dropped the account's tokens with it.
    final tokenStorage = ref.read(tokenStorageProvider);
    await tokenStorage.clear();
    resetSessionScopedProviders(ref);
    state = const AuthLoggedOut();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
