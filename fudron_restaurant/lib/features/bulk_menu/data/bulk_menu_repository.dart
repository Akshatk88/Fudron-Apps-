import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/bulk_menu/domain/bulk_menu_models.dart';

/// Server limits (bulkMenu/constants.js LIMITS).
const int kBulkMaxFileBytes = 10 * 1024 * 1024;
const int kBulkMaxRowsPerSheet = 5000;

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// A failed bulk-menu call: the server's message, the HTTP status and, for
/// file-level problems, the machine `code` (MISSING_COLUMNS, TOO_MANY_ROWS...).
class BulkMenuException implements Exception {
  BulkMenuException(this.message, {this.statusCode, this.code = ''});

  final String message;
  final int? statusCode;
  final String code;

  /// 410: the validated package expired on the server — upload again.
  bool get isExpired => statusCode == 410;

  /// 409: the import was already started (double tap / second device).
  bool get isAlreadyStarted => statusCode == 409;

  @override
  String toString() => message;

  /// Builds one from whatever Dio threw.
  static BulkMenuException from(Object error, String fallback) {
    if (error is BulkMenuException) return error;
    int? status;
    dynamic body;
    String? message;
    if (error is DioException) {
      status = error.response?.statusCode;
      body = error.response?.data;
      final inner = error.error;
      if (inner is ApiException) {
        status ??= inner.statusCode;
        if (inner.data is Map) body = inner.data;
        message = inner.message;
      }
    } else if (error is ApiException) {
      status = error.statusCode;
      body = error.data;
      message = error.message;
    }
    body = _decodeBody(body);
    var code = '';
    if (body is Map) {
      final m = body['message'];
      if (m != null && m.toString().isNotEmpty) message = m.toString();
      code = body['code']?.toString() ?? '';
    }
    if (status == 413 && (body is! Map || body['message'] == null)) {
      // A proxy limit (no JSON) — the generic text talks about images.
      message = 'The Excel file is too large (max 10 MB).';
    }
    return BulkMenuException(
      (message == null || message.isEmpty) ? fallback : message,
      statusCode: status,
      code: code,
    );
  }

  static dynamic _decodeBody(dynamic body) {
    if (body is List<int>) {
      try {
        return jsonDecode(utf8.decode(body));
      } catch (_) {
        return null;
      }
    }
    if (body is String) {
      try {
        return jsonDecode(body);
      } catch (_) {
        return body;
      }
    }
    return body;
  }
}

/// `/food/restaurant/bulk-menu/*` (restaurant.routes.js).
class BulkMenuRepository {
  BulkMenuRepository(this._dio);

  final Dio _dio;

  static const _base = '/food/restaurant/bulk-menu';

  /// `GET /template?entity=&full=` -> the .xlsx bytes.
  Future<Uint8List> downloadTemplate(
    BulkEntity entity, {
    bool full = false,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        '$_base/template',
        queryParameters: {'entity': entity.value, 'full': full ? '1' : '0'},
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw BulkMenuException('The template could not be downloaded.');
      }
      return data is Uint8List ? data : Uint8List.fromList(data);
    } catch (e) {
      throw BulkMenuException.from(e, 'The template could not be downloaded.');
    }
  }

  /// `POST /validate?entity=` with the workbook in the multipart field `file`.
  Future<BulkValidation> validate({
    required BulkEntity entity,
    required Uint8List bytes,
    required String fileName,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(_xlsxMime),
        ),
      });
      final response = await _dio.post(
        '$_base/validate',
        queryParameters: {'entity': entity.value},
        data: form,
        onSendProgress: onSendProgress,
        options: Options(
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      return BulkValidation.fromJson(response.data);
    } catch (e) {
      throw BulkMenuException.from(e, 'The Excel file could not be checked.');
    }
  }

  /// `POST /imports/:jobId/start` -> 202 queued. 409 already started, 410
  /// package expired, 400 nothing valid to import.
  Future<BulkImportStart> start(
    String jobId, {
    DuplicateMode duplicateMode = DuplicateMode.skip,
  }) async {
    try {
      final response = await _dio.post(
        '$_base/imports/$jobId/start',
        data: {'duplicateMode': duplicateMode.value},
      );
      return BulkImportStart.fromJson(response.data);
    } catch (e) {
      throw BulkMenuException.from(e, 'The import could not be started.');
    }
  }

  /// `GET /imports/:jobId` — rows are included once the job has finished.
  Future<BulkImportStatus> status(String jobId) async {
    try {
      final response = await _dio.get('$_base/imports/$jobId');
      return BulkImportStatus.fromJson(response.data);
    } catch (e) {
      throw BulkMenuException.from(e, 'Could not read the import progress.');
    }
  }
}

final bulkMenuRepositoryProvider = Provider<BulkMenuRepository>((ref) {
  return BulkMenuRepository(ref.watch(dioProvider));
});
