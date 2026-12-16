import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/data/models/delivery_partner.dart';
import 'models/rider_rating.dart';

class ProfileRepository {
  ProfileRepository(this._dio);

  final Dio _dio;

  /// `PATCH /food/delivery/profile` (multipart-capable profile completion).
  Future<Result<DeliveryPartner, AppError>> updateProfile(
    Map<String, dynamic> fields,
  ) => _patch(ApiEndpoints.profile, fields);

  /// `PATCH /food/delivery/profile/details` → `data.partner`.
  Future<Result<DeliveryPartner, AppError>> updateProfileDetails(
    Map<String, dynamic> fields,
  ) => _patch(ApiEndpoints.profileDetails, fields);

  /// `PATCH /food/delivery/profile/bank-details`.
  Future<Result<void, AppError>> updateBankDetails({
    required String accountHolderName,
    required String accountNumber,
    required String ifscCode,
    required String bankName,
    String? upiId,
  }) async {
    try {
      await _dio.patch(
        ApiEndpoints.profileBankDetails,
        data: {
          'documents': {
            'bankDetails': {
              'accountHolderName': accountHolderName,
              'accountNumber': accountNumber,
              'ifscCode': ifscCode,
              'bankName': bankName,
              'upiId': upiId ?? '',
            },
          },
        },
      );
      return const Result.success(null);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  /// `POST /food/delivery/profile/photo-base64` with `{ base64 }`; the partner
  /// comes back as `data.partner`.
  Future<Result<DeliveryPartner, AppError>> uploadProfilePhotoBase64(
    String base64Image,
  ) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.profilePhotoBase64,
        data: {'base64': base64Image, 'mimeType': 'image/jpeg'},
      );
      final body = res.data['data'] as Map<String, dynamic>;
      final partner = body['partner'] ?? body['user'] ?? body;
      return Result.success(
        DeliveryPartner.fromJson(partner as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  /// Online/offline toggle: `PATCH /availability` with `{ status }` ONLY.
  Future<Result<DeliveryPartner, AppError>> updateAvailability(
    bool isOnline, {
    double? lat,
    double? lng,
  }) async {
    final result = await _patch(ApiEndpoints.availability, {
      'status': isOnline ? 'online' : 'offline',
    });
    if (isOnline && lat != null && lng != null) {
      final ok = result.maybeWhen(success: (_) => true, orElse: () => false);
      if (ok) await updateLocation(lat, lng);
    }
    return result;
  }

  /// Location heartbeat: `PATCH /availability` with `{ latitude, longitude }`.
  Future<Result<void, AppError>> updateLocation(double lat, double lng) async {
    try {
      await _dio.patch(
        ApiEndpoints.availability,
        data: {'latitude': lat, 'longitude': lng},
      );
      return const Result.success(null);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  /// `DELETE /food/delivery/profile` (soft delete; refresh tokens revoked).
  Future<Result<void, AppError>> deleteAccount() async {
    try {
      await _dio.delete(ApiEndpoints.deleteAccount);
      return const Result.success(null);
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  /// `POST /food/delivery/reverify` — a server stub answering `{ success,
  /// message }` with no data.
  Future<Result<DeliveryPartner, AppError>> reverify(FormData formData) async {
    try {
      final res = await _dio.post(ApiEndpoints.reverify, data: formData);
      final data = res.data['data'];
      return Result.success(
        DeliveryPartner.fromJson(
          data is Map<String, dynamic> ? data : const <String, dynamic>{},
        ),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  Future<Result<DeliveryPartner, AppError>> _patch(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _dio.patch(path, data: data);
      final body = res.data['data'] as Map<String, dynamic>;
      final user = body['partner'] ?? body['user'] ?? body;
      return Result.success(
        DeliveryPartner.fromJson(user as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      return Result.failure(_mapError(e));
    } on Object catch (_) {
      return Result.failure(NetworkError('Unexpected response from server'));
    }
  }

  /// `GET /food/delivery/ratings`.
  Future<Result<RiderRatingsPage?, AppError>> getMyRatings({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final res = await _dio.get(
        ApiEndpoints.myRatings,
        queryParameters: {'page': page, 'limit': limit},
      );
      final body = res.data;
      final data = body is Map && body['data'] is Map
          ? (body['data'] as Map).cast<String, dynamic>()
          : const <String, dynamic>{};
      return Result.success(RiderRatingsPage.fromJson(data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const Result.success(null);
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

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.read(dioProvider));
});
