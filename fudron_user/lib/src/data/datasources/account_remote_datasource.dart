import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../models/user_model.dart';
import '../models/wallet_model.dart';

/// Wallet, referrals, notification inbox and FCM registration — the
/// account-scoped endpoints under `/food/user`, `/food/notifications` and
/// `/fcm-tokens`.
class AccountRemoteDataSource {
  final ApiClient _client;
  final TokenStorage _tokens;

  const AccountRemoteDataSource(this._client, this._tokens);

  // wallet

  Future<WalletModel> getWallet() async {
    final data = await _client.get<Map<String, dynamic>>(ApiPaths.wallet);
    final wallet = data['wallet'];
    return WalletModel.fromApi(
      wallet is Map ? wallet.cast<String, dynamic>() : data,
    );
  }

  /// Creates a Razorpay order for a top-up.
  Future<Map<String, dynamic>> createTopupOrder(double amount) async {
    final data = await _client.post<Map<String, dynamic>>(
      '${ApiPaths.wallet}/topup/order',
      body: {'amount': amount},
    );
    return ((data['razorpay'] as Map?) ?? const {}).cast<String, dynamic>();
  }

  /// Idempotent — re-verifying a completed top-up returns the wallet unchanged
  /// rather than double-crediting.
  Future<WalletModel> verifyTopup({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required double amount,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      '${ApiPaths.wallet}/topup/verify',
      body: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
        'amount': amount,
      },
    );
    final wallet = data['wallet'];
    return WalletModel.fromApi(
      wallet is Map ? wallet.cast<String, dynamic>() : data,
    );
  }

  // pay later

  /// The live backend has no Pay Later routes: report an ineligible account
  /// without a request, which hides the cart option and the profile tile.
  Future<PayLaterAccount> getPayLaterAccount() async {
    return PayLaterAccount.fromApi(const {'eligible': false});
  }

  Future<PayLaterAccount> repayPayLaterFromWallet() async {
    await _client.post<Map<String, dynamic>>(ApiPaths.payLaterRepayWallet);
    return getPayLaterAccount();
  }

  /// Creates a Razorpay order for the current due.
  Future<Map<String, dynamic>> startPayLaterRazorpayRepayment() async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiPaths.payLaterRepayRazorpayStart,
    );
    return data;
  }

  Future<PayLaterAccount> verifyPayLaterRazorpayRepayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    await _client.post<Map<String, dynamic>>(
      ApiPaths.payLaterRepayRazorpayVerify,
      body: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return getPayLaterAccount();
  }

  Future<CashbackHistory> getCashbackHistory({
    int page = 1,
    int limit = 20,
  }) async {
    // No /food/user/cashback route on the live backend — empty, no request.
    return CashbackHistory.fromApi(const {});
  }

  /// No /food/user/refunds route on the live backend — empty, no request.
  Future<RefundHistory> getRefundHistory({int page = 1, int limit = 20}) async {
    return RefundHistory.fromApi(const {});
  }

  /// The settings route is admin-only on the live backend — no request.
  Future<CashbackSettings> getCashbackSettings() async {
    return CashbackSettings.fromApi(const {});
  }

  // referrals

  Future<ReferralDetails> getReferralDetails() async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.referralDetails,
    );
    return ReferralDetails.fromApi(data);
  }

  // notifications

  Future<({List<AppNotification> items, int unreadCount, int totalPages})>
  getInbox({int page = 1, int limit = 20}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiPaths.notificationInbox,
      query: {'page': page, 'limit': limit},
    );
    final items = ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => AppNotification.fromApi(e.cast<String, dynamic>()))
        .toList();
    // Notifications use `pagination`, unlike orders (`meta`) and restaurants
    // (flat `total`).
    final pagination =
        (data['pagination'] as Map?)?.cast<String, dynamic>() ?? const {};
    return (
      items: items,
      unreadCount: (data['unreadCount'] as num?)?.toInt() ?? 0,
      totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  Future<void> markRead(String id) async {
    await _client.patch<dynamic>(
      '${ApiPaths.notificationInbox.replaceAll('/inbox', '')}/$id/read',
    );
  }

  Future<void> deleteNotification(String id) async {
    await _client.delete<dynamic>(
      '${ApiPaths.notificationInbox.replaceAll('/inbox', '')}/$id',
    );
  }

  Future<void> clearInbox() async {
    await _client.delete<dynamic>('${ApiPaths.notificationInbox}/all');
  }

  // fcm token

  /// Mobile variant — POST /api/v1/fcm-tokens/mobile/save
  Future<bool> saveFcmToken(String token, {UserModel? user}) async {
    // Never log the JWT, phone number or push token.
    String? jwt;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        jwt = await _tokens.accessToken;
      } catch (_) {
        jwt = null;
      }
      if (jwt != null && jwt.isNotEmpty) break;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    if (jwt == null || jwt.isEmpty) {
      if (kDebugMode) {
        debugPrint('[FCM] Save token skipped: not signed in yet.');
      }
      return false;
    }
    final bodyMap = {'token': token};
    if (kDebugMode) {
      debugPrint('[FCM] Saving push token.');
    }

    try {
      final res = await _client.raw.post<dynamic>(
        ApiPaths.fcmSaveMobile,
        data: bodyMap,
        options: Options(
          headers: {
            'Authorization': 'Bearer $jwt',
            'Content-Type': 'application/json',
          },
        ),
      );

      final statusCode = res.statusCode ?? 0;
      final ok = statusCode >= 200 && statusCode < 300;
      if (kDebugMode) debugPrint('[FCM] Save token → HTTP $statusCode');
      return ok;
    } catch (e) {
      if (kDebugMode) debugPrint('[FCM] Save token failed: ${e.runtimeType}');
      return false;
    }
  }

  Future<void> removeFcmToken(String token) async {
    await _client.delete<dynamic>(
      ApiPaths.fcmRemove,
      body: {'token': token, 'platform': 'mobile'},
    );
  }
}
