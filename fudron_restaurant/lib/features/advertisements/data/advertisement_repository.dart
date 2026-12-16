import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/core/utils/multipart_utils.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';

/// The restaurant's own ads — `/food/restaurant/advertisements` (web:
/// Advertisements / New / Edit / Ad details).
class AdvertisementRepository {
  AdvertisementRepository(this._dio);

  final Dio _dio;

  static const _base = '/food/restaurant/advertisements';

  AdvertisementModel _one(dynamic data) =>
      AdvertisementModel.fromJson(Map<String, dynamic>.from(data as Map));

  /// `GET /advertisements` → the ad array (newest first, deleted ones left
  /// out).
  Future<List<AdvertisementModel>> list() async {
    final response = await _dio.get(_base);
    final body = response.data;
    final List<dynamic> list = body is List ? body : const [];
    return list
        .whereType<Map>()
        .map((e) => AdvertisementModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AdvertisementModel> get(String id) async {
    final response = await _dio.get('$_base/$id');
    return _one(response.data);
  }

  /// `validity` as the server parses it: "YYYY-MM-DD to YYYY-MM-DD" (IST days).
  FormData _form({
    required String title,
    required String description,
    required String adsType,
    required String startDay,
    required String endDay,
  }) {
    return FormData.fromMap({
      'title': title,
      'description': description,
      'adsType': adsType,
      'validity': '$startDay to $endDay',
    });
  }

  /// `POST /advertisements` → the created ad (Pending).
  Future<AdvertisementModel> create({
    required String title,
    required String description,
    required String adsType,
    required String startDay,
    required String endDay,
    required XFile image,
  }) async {
    final data = _form(
      title: title,
      description: description,
      adsType: adsType,
      startDay: startDay,
      endDay: endDay,
    );
    data.files.add(MapEntry('image', await xFileToMultipart(image)));
    final response = await _dio.post(_base, data: data);
    return _one(response.data);
  }

  /// `PUT /advertisements/:id` → the ad, back to Pending for re-approval.
  Future<AdvertisementModel> update(
    String id, {
    required String title,
    required String description,
    required String adsType,
    required String startDay,
    required String endDay,
    XFile? image,
  }) async {
    final data = _form(
      title: title,
      description: description,
      adsType: adsType,
      startDay: startDay,
      endDay: endDay,
    );
    if (image != null) {
      data.files.add(MapEntry('image', await xFileToMultipart(image)));
    }
    final response = await _dio.put('$_base/$id', data: data);
    return _one(response.data);
  }

  /// `PATCH /advertisements/:id/pause` toggles Approved <-> Paused.
  Future<AdvertisementModel> togglePause(String id) async {
    final response = await _dio.patch('$_base/$id/pause');
    return _one(response.data);
  }

  /// `DELETE /advertisements/:id` (soft delete on the server).
  Future<void> delete(String id) async {
    await _dio.delete('$_base/$id');
  }

  /// `GET /advertisements/billing` — totals, today's live estimate and the
  /// day-wise charges; [adId] scopes it to one ad.
  Future<AdBilling> billing({String? adId, int limit = 60}) async {
    final response = await _dio.get(
      '$_base/billing',
      queryParameters: {'limit': limit, 'adId': ?adId},
    );
    final body = response.data;
    return AdBilling.fromJson(
      body is Map ? Map<String, dynamic>.from(body) : const {},
    );
  }
}

final advertisementRepositoryProvider = Provider<AdvertisementRepository>((
  ref,
) {
  return AdvertisementRepository(ref.watch(dioProvider));
});
