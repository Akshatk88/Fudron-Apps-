import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';

class SupportRepository {
  SupportRepository(this._dio);

  final Dio _dio;

  Future<Result<Map<String, dynamic>, AppError>> createSupportTicket({
    required String subject,
    required String description,
    String? category,
    String? orderId,
  }) => _post(ApiEndpoints.supportTickets, {
    'subject': subject,
    'description': description,
    'category': ?category,
    'orderId': ?orderId,
  });

  Future<Result<List<Map<String, dynamic>>, AppError>> getSupportTickets() =>
      _getList(ApiEndpoints.supportTickets);

  Future<Result<Map<String, dynamic>, AppError>> getSupportTicketDetails(
    String id,
  ) => _get(ApiEndpoints.supportTicketDetails(id));

  /// `GET /emergency-help` → `{ medicalEmergency, accidentHelpline,
  /// contactPolice, insurance }` phone numbers.
  Future<Result<Map<String, dynamic>, AppError>> getEmergencyHelp() =>
      _get(ApiEndpoints.emergencyHelp);

  Future<Result<Map<String, dynamic>, AppError>> _get(String path) async {
    try {
      final res = await _dio.get(path);
      return Result.success(res.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  Future<Result<List<Map<String, dynamic>>, AppError>> _getList(
    String path,
  ) async {
    try {
      final res = await _dio.get(path);
      final data = res.data['data'];
      // `GET /support-tickets` → `data: { tickets: [...] }`.
      final list =
          (data is Map<String, dynamic>
                  ? (data['tickets'] ?? data['data'])
                  : data)
              as List<dynamic>?;
      return Result.success(
        (list ?? []).whereType<Map<String, dynamic>>().toList(),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  Future<Result<Map<String, dynamic>, AppError>> _post(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _dio.post(path, data: data);
      return Result.success(res.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  AppError _mapError(DioException e) {
    final responseData = e.response?.data;
    final message = responseData is Map<String, dynamic>
        ? (responseData['message']?.toString() ??
              responseData['error']?.toString() ??
              e.message ??
              'Something went wrong')
        : (e.message ?? 'Something went wrong');
    return NetworkError(message);
  }
}

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return SupportRepository(ref.read(dioProvider));
});
