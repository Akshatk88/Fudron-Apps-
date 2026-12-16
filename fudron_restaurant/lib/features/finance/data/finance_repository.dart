import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/finance/domain/finance_model.dart';
import 'package:food_user_application/features/finance/domain/withdrawal_model.dart';

class FinanceRepository {
  FinanceRepository(this._dio);

  final Dio _dio;

  Future<FinanceModel> getFinance() async {
    final response = await _dio.get('/food/restaurant/finance');
    return FinanceModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// `GET /food/restaurant/withdrawals` → `{ withdrawals, total, page, ... }`.
  Future<List<WithdrawalModel>> listWithdrawals() async {
    final response = await _dio.get(
      '/food/restaurant/withdrawals',
      queryParameters: {'limit': 100},
    );
    final body = response.data;
    final list = body is Map
        ? (body['withdrawals'] as List? ?? [])
        : (body as List? ?? []);
    return list
        .map(
          (e) => WithdrawalModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> requestWithdrawal({
    required double amount,
    required Map<String, String> bankDetails,
  }) async {
    await _dio.post(
      '/food/restaurant/withdraw',
      data: {'amount': amount, 'bankDetails': bankDetails},
    );
  }
}

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(ref.watch(dioProvider));
});
