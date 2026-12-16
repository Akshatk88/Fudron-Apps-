import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../storage/token_storage.dart';
import 'auth_event_bus.dart';
import 'auth_interceptor.dart';
import 'rate_limit_interceptor.dart';
import 'retry_get_interceptor.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
    ),
  );

  dio.interceptors.add(RateLimitInterceptor());
  dio.interceptors.add(
    AuthInterceptor(
      tokenStorage: ref.read(tokenStorageProvider),
      authEventBus: ref.read(authEventBusProvider),
    ),
  );
  dio.interceptors.add(RetryGetInterceptor());
  dio.interceptors.add(_FriendlyErrorInterceptor());

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        request: false,
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ),
    );
  }

  return dio;
});

/// Repositories fall back to `DioException.message` when the server sent no
/// JSON `message`.
class _FriendlyErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final data = err.response?.data;
    final hasServerMessage =
        data is Map && (data['message'] ?? data['error']) != null;
    if (hasServerMessage) return handler.next(err);

    final status = err.response?.statusCode;
    final String message;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        message =
            'Connection timed out. Please check your internet and try again.';
      case DioExceptionType.connectionError:
        message = 'No internet connection. Please try again.';
      case DioExceptionType.cancel:
        return handler.next(err);
      default:
        if (status == 404) {
          message =
              'This feature is not available on the server yet. Please contact Fudron support.';
        } else if (status == 413) {
          message = 'The file is too large. Please choose a smaller image.';
        } else if (status != null && status >= 500) {
          message = 'Server error. Please try again in a moment.';
        } else {
          message = 'Something went wrong. Please try again.';
        }
    }
    handler.next(err.copyWith(message: message));
  }
}
