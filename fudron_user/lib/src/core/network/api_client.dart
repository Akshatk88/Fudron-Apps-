import 'dart:convert';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../error/failures.dart';
import '../storage/token_storage.dart';
import '../utils/localizations.dart';

/// The single Dio instance for the whole app.
class ApiClient {
  final Dio _dio;
  final TokenStorage _tokens;

  /// Invoked when the session is unrecoverable (refresh failed / no refresh
  /// token).
  final void Function()? onSessionExpired;

  /// Guards against N concurrent 401s firing N refresh calls.
  Future<bool>? _refreshInFlight;

  /// In-memory GET cache.
  final _CacheInterceptor _cacheInterceptor = _CacheInterceptor();

  /// How a 429 retry waits; injectable so tests don't sleep for real.
  final Future<void> Function(Duration) _sleep;

  ApiClient({
    required TokenStorage tokens,
    this.onSessionExpired,
    Dio? dio,
    @visibleForTesting Future<void> Function(Duration)? sleep,
  }) : _tokens = tokens,
       _sleep = sleep ?? Future<void>.delayed,
       _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.receiveTimeout
      ..headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      }
      // We handle non-2xx ourselves so the envelope's `message` survives.
      ..validateStatus = (s) => s != null && s < 500;

    _dio.interceptors.addAll([
      _cacheInterceptor,
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    ]);
  }

  Dio get raw => _dio;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] != true) {
      final token = await _tokens.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    _log('→ ${options.method} ${options.path}');
    handler.next(options);
  }

  void _onResponse(Response response, ResponseInterceptorHandler handler) {
    _log('← ${response.statusCode} ${response.requestOptions.path}');
    handler.next(response);
  }

  void _onError(DioException e, ErrorInterceptorHandler handler) {
    _log('✗ ${e.requestOptions.path} — ${e.type} ${e.message}');
    handler.next(e);
  }

  void _log(String msg) {
    if (kDebugMode) developer.log(msg, name: 'API');
  }

  // verbs

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
    Duration? cacheTtl,
    void Function(T cached)? onCache,
  }) {
    if (onCache != null) {
      final cached = _cacheInterceptor.peek<T>(path, _clean(query));
      if (cached != null) onCache(cached);
    }
    return _send<T>(
      () => _dio.get(
        path,
        queryParameters: _clean(query),
        options: _opts(auth, cacheTtl: cacheTtl),
      ),
      auth: auth,
      retryRateLimit: true,
    );
  }

  Future<T> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) => _send<T>(
    () => _dio.post(
      path,
      data: body,
      queryParameters: _clean(query),
      options: _opts(auth),
    ),
    auth: auth,
  );

  Future<T> patch<T>(String path, {Object? body, bool auth = true}) => _send<T>(
    () => _dio.patch(path, data: body, options: _opts(auth)),
    auth: auth,
  );

  Future<T> put<T>(String path, {Object? body, bool auth = true}) => _send<T>(
    () => _dio.put(path, data: body, options: _opts(auth)),
    auth: auth,
  );

  Future<T> delete<T>(String path, {Object? body, bool auth = true}) =>
      _send<T>(
        () => _dio.delete(path, data: body, options: _opts(auth)),
        auth: auth,
      );

  Options _opts(bool auth, {Duration? cacheTtl}) =>
      Options(extra: {'skipAuth': !auth, 'cacheTtl': ?cacheTtl});

  /// Drops null-valued query params so we never send `?city=null`.
  Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v != null) out[k] = v;
    });
    return out.isEmpty ? null : out;
  }

  // execution

  /// [retryRateLimit]: answer a 429 by waiting and replaying the request once.
  Future<T> _send<T>(
    Future<Response> Function() call, {
    bool auth = true,
    bool didRetry = false,
    bool retryRateLimit = false,
  }) async {
    try {
      final response = await call();
      final status = response.statusCode ?? 0;

      // The global per-IP limiter (shared by everyone behind one carrier NAT)
      // answers 429.
      if (status == 429 && retryRateLimit) {
        final wait = rateLimitRetryDelay(response.headers.value('retry-after'));
        if (wait != null) {
          _log('429 ${response.requestOptions.path} — retrying in $wait');
          await _sleep(wait);
          return await _send<T>(call, auth: auth, didRetry: didRetry);
        }
      }

      // Only a request made with the session can say the session expired.
      if (status == 401 && auth && !didRetry) {
        final refreshed = await _refreshOnce();
        if (refreshed) return await _send<T>(call, auth: auth, didRetry: true);
        final remaining = await _tokens.refreshToken;
        if (remaining == null || remaining.isEmpty) onSessionExpired?.call();
        throw AuthFailure(_messageOf(response));
      }

      if (status >= 200 && status < 300) return _unwrap<T>(response);

      throw _failureFor(status, _messageOf(response), response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  /// Unwraps `{ success, message, data }`.
  T _unwrap<T>(Response response) {
    final body = response.data;
    if (body is Map<String, dynamic>) {
      if (body['success'] == false) {
        throw _failureFor(response.statusCode ?? 0, _messageOf(response), body);
      }
      if (body.containsKey('data')) return body['data'] as T;
    }
    return body as T;
  }

  String? _messageOf(Response response) {
    final body = response.data;
    if (body is! Map) return null;
    for (final key in const ['message', 'error']) {
      final value = body[key];
      if (value is String && value.isNotEmpty) return value;
    }
    return null;
  }

  Failure _failureFor(int status, String? message, dynamic body) {
    switch (status) {
      case 400:
      case 422:
        return ValidationFailure(message, _fieldErrors(body));
      case 401:
      case 403:
        return AuthFailure(message);
      case 404:
        return NotFoundFailure(message);
      case 429:
        return RateLimitFailure(rateLimitMessage(message));
      default:
        return ServerFailure(message, status);
    }
  }

  /// Best-effort extraction of `errors: [{ path/field, msg/message }]`, which
  /// is what express-validator emits.
  Map<String, String> _fieldErrors(dynamic body) {
    if (body is! Map) return const {};
    final errors = body['errors'];
    if (errors is! List) return const {};
    final out = <String, String>{};
    for (final e in errors) {
      if (e is Map) {
        final key = (e['path'] ?? e['param'] ?? e['field'])?.toString();
        final msg = (e['msg'] ?? e['message'])?.toString();
        if (key != null && msg != null) out[key] = msg;
      }
    }
    return out;
  }

  Failure _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutFailure();
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badCertificate:
        return NetworkFailure(appL10n.errSecureConnectionFailed);
      case DioExceptionType.cancel:
        return ServerFailure(appL10n.errRequestCancelled);
      case DioExceptionType.badResponse:
        final r = e.response;
        return _failureFor(
          r?.statusCode ?? 0,
          _messageOf(r ?? Response(requestOptions: e.requestOptions)),
          r?.data,
        );
      default:
        return e.error is Failure ? e.error as Failure : const NetworkFailure();
    }
  }

  // refresh

  /// Single-flight refresh: concurrent 401s all await the same call.
  Future<bool> _refreshOnce() {
    return _refreshInFlight ??= _doRefresh().whenComplete(
      () => _refreshInFlight = null,
    );
  }

  Future<bool> _doRefresh() async {
    final refresh = await _tokens.refreshToken;
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final res = await _dio.post(
        ApiPaths.refreshToken,
        data: {'refreshToken': refresh},
        options: Options(extra: {'skipAuth': true}),
      );
      final status = res.statusCode ?? 0;
      // Only an explicit rejection of the refresh token ends the session; a
      // server hiccup must not log the user out.
      if (status == 400 || status == 401 || status == 403) {
        await _tokens.clear();
        return false;
      }
      final data = res.data is Map ? res.data['data'] : null;
      final access = data is Map ? data['accessToken'] as String? : null;
      final newRefresh = data is Map ? data['refreshToken'] as String? : null;
      if (access == null || access.isEmpty) return false;
      await _tokens.save(
        accessToken: access,
        refreshToken: newRefresh ?? refresh,
      );
      _log('token refreshed');
      return true;
    } catch (_) {
      // Timeout / no connection / 5xx: keep the tokens so the next request can
      // refresh again once the network is back.
      return false;
    }
  }
}

/// Shown for a 429 from the global per-IP limiter.
String get rateLimitFriendlyMessage => appL10n.errTooManyRequests;

/// The global limiter's generic "Too many requests, please try again later."
/// (or no message) becomes [rateLimitFriendlyMessage].
@visibleForTesting
String rateLimitMessage(String? serverMessage) {
  final message = serverMessage?.trim() ?? '';
  if (message.isEmpty ||
      message.toLowerCase().startsWith('too many requests')) {
    return rateLimitFriendlyMessage;
  }
  return message;
}

/// Waits longer than this are not retried: the limiter's window is 15 minutes,
/// and a screen stuck on a spinner is worse than a message.
const Duration rateLimitMaxRetryWait = Duration(seconds: 10);

/// Used when a 429 carries no usable `Retry-After`.
const Duration rateLimitDefaultRetryWait = Duration(seconds: 3);

/// How long to wait before replaying a GET that got a 429, or null to not
/// retry.
@visibleForTesting
Duration? rateLimitRetryDelay(String? retryAfter) {
  final seconds = int.tryParse(retryAfter?.trim() ?? '');
  if (seconds == null || seconds < 0) return rateLimitDefaultRetryWait;
  final wait = Duration(seconds: seconds);
  return wait > rateLimitMaxRetryWait ? null : wait;
}

/// Caches successful GET responses in memory, backed by [SharedPreferences] so
/// a kill-and-relaunch doesn't lose them (opt in via `cacheTtl` in
/// [ApiClient.get]).
class _CacheInterceptor extends Interceptor {
  static const _prefsKey = 'http_cache_v1';

  final Map<String, _CacheEntry> _cache = {};

  _CacheInterceptor() {
    _hydrate();
  }

  Future<void> _hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      (jsonDecode(raw) as Map<String, dynamic>).forEach((key, value) {
        final entry = value as Map<String, dynamic>;
        _cache[key] = _CacheEntry(
          entry['data'],
          DateTime.parse(entry['expiresAt'] as String),
        );
      });
    } catch (_) {
      // Corrupt or old-shape cache — start fresh rather than crash on it.
    }
  }

  /// A still-fresh cached value, or null if nothing usable is cached.
  T? peek<T>(String path, Map<String, dynamic>? query) {
    final hit = _cache[_keyFor(path, query)];
    if (hit == null || hit.expiresAt.isBefore(DateTime.now())) return null;
    return hit.data as T;
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final ttl = response.requestOptions.extra['cacheTtl'] as Duration?;
    final status = response.statusCode ?? 0;
    if (ttl != null && status >= 200 && status < 300) {
      final key = _keyFor(
        response.requestOptions.path,
        response.requestOptions.queryParameters,
      );
      _cache[key] = _CacheEntry(response.data, DateTime.now().add(ttl));
      _persist();
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.requestOptions.extra['cacheTtl'] != null) {
      final hit =
          _cache[_keyFor(
            err.requestOptions.path,
            err.requestOptions.queryParameters,
          )];
      if (hit != null) {
        handler.resolve(
          Response(
            requestOptions: err.requestOptions,
            data: hit.data,
            statusCode: 200,
          ),
        );
        return;
      }
    }
    handler.next(err);
  }

  /// Fire-and-forget: writes the whole cache back as one blob.
  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final json = _cache.map(
      (k, v) => MapEntry(k, {
        'data': v.data,
        'expiresAt': v.expiresAt.toIso8601String(),
      }),
    );
    await prefs.setString(_prefsKey, jsonEncode(json));
  }

  String _keyFor(String path, Map<String, dynamic>? query) {
    final sorted = (query ?? const {}).entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return '$path?${sorted.map((e) => '${e.key}=${e.value}').join('&')}';
  }
}

class _CacheEntry {
  final dynamic data;
  final DateTime expiresAt;

  _CacheEntry(this.data, this.expiresAt);
}
