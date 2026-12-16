import 'package:dio/dio.dart';

/// Stops the app from hammering a server that already said "too many requests".
class RateLimitInterceptor extends Interceptor {
  static DateTime? _blockedUntil;

  static const _minBackoff = Duration(seconds: 5);
  static const _maxBackoff = Duration(seconds: 120);
  static const _fallbackBackoff = Duration(seconds: 30);

  /// Marks a request that must go out even while backing off.
  static const bypassKey = 'bypass_rate_limit_backoff';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final until = _blockedUntil;
    if (until != null &&
        options.method == 'GET' &&
        options.extra[bypassKey] != true) {
      if (DateTime.now().isBefore(until)) {
        return handler.reject(
          DioException.badResponse(
            statusCode: 429,
            requestOptions: options,
            response: Response<dynamic>(
              requestOptions: options,
              statusCode: 429,
              data: const {
                'success': false,
                'message': 'Too many requests, please try again later.',
              },
            ),
          ),
          true,
        );
      }
      _blockedUntil = null;
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 429) {
      final wait = _waitFrom(err.response!);
      final candidate = DateTime.now().add(wait);
      final current = _blockedUntil;
      if (current == null || candidate.isAfter(current)) {
        _blockedUntil = candidate;
      }
    }
    handler.next(err);
  }

  /// `Retry-After` / `RateLimit-Reset` are both "seconds until the window
  /// resets".
  Duration _waitFrom(Response<dynamic> response) {
    final raw =
        response.headers.value('retry-after') ??
        response.headers.value('ratelimit-reset');
    final seconds = int.tryParse(raw ?? '');
    if (seconds == null) return _fallbackBackoff;
    final wait = Duration(seconds: seconds);
    if (wait < _minBackoff) return _minBackoff;
    if (wait > _maxBackoff) return _maxBackoff;
    return wait;
  }
}
