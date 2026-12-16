import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/core/error/failures.dart';
import 'package:food_user_application/src/core/network/api_client.dart';
import 'package:food_user_application/src/core/storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers each request with the next queued response.
class _QueueAdapter implements HttpClientAdapter {
  final List<ResponseBody> responses;
  final List<RequestOptions> requests = [];

  _QueueAdapter(this.responses);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responses.removeAt(0);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(
  int status,
  Map<String, dynamic> body, {
  String? retryAfter,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      'retry-after': ?(retryAfter == null ? null : [retryAfter]),
    },
  );
}

const _limited = {
  'success': false,
  'message': 'Too many requests, please try again later.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _QueueAdapter adapter;
  late List<Duration> slept;

  ApiClient build(List<ResponseBody> responses) {
    adapter = _QueueAdapter(responses);
    final dio = Dio()..httpClientAdapter = adapter;
    return ApiClient(
      tokens: TokenStorage(),
      dio: dio,
      sleep: (d) async => slept.add(d),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    slept = [];
  });

  group('rateLimitRetryDelay', () {
    test('uses Retry-After seconds when short', () {
      expect(rateLimitRetryDelay('2'), const Duration(seconds: 2));
      expect(rateLimitRetryDelay(' 10 '), const Duration(seconds: 10));
      expect(rateLimitRetryDelay('0'), Duration.zero);
    });

    test('defaults to 3 s when absent or unparseable', () {
      expect(rateLimitRetryDelay(null), const Duration(seconds: 3));
      expect(rateLimitRetryDelay(''), const Duration(seconds: 3));
      expect(
        rateLimitRetryDelay('Wed, 21 Oct 2026 07:28:00 GMT'),
        const Duration(seconds: 3),
      );
    });

    test('does not retry a long wait', () {
      expect(rateLimitRetryDelay('11'), isNull);
      expect(rateLimitRetryDelay('632'), isNull);
    });
  });

  group('rateLimitMessage', () {
    test('replaces the generic limiter message', () {
      expect(rateLimitMessage(null), rateLimitFriendlyMessage);
      expect(rateLimitMessage(''), rateLimitFriendlyMessage);
      expect(
        rateLimitMessage('Too many requests, please try again later.'),
        rateLimitFriendlyMessage,
      );
    });

    test('keeps a specific reason', () {
      const otp =
          'Too many OTP requests for this number. Please try again later.';
      expect(rateLimitMessage(otp), otp);
    });
  });

  group('ApiClient on 429', () {
    test('GET retries once after Retry-After and succeeds', () async {
      final client = build([
        _json(429, _limited, retryAfter: '2'),
        _json(200, {
          'success': true,
          'data': {'ok': true},
        }),
      ]);
      final data = await client.get<Map<String, dynamic>>('/x', auth: false);
      expect(data, {'ok': true});
      expect(adapter.requests, hasLength(2));
      expect(slept, [const Duration(seconds: 2)]);
    });

    test('GET waits 3 s without Retry-After', () async {
      final client = build([
        _json(429, _limited),
        _json(200, {'success': true, 'data': <String, dynamic>{}}),
      ]);
      await client.get<Map<String, dynamic>>('/x', auth: false);
      expect(slept, [const Duration(seconds: 3)]);
    });

    test('GET retries only once, then a friendly RateLimitFailure', () async {
      final client = build([
        _json(429, _limited, retryAfter: '1'),
        _json(429, _limited, retryAfter: '1'),
      ]);
      await expectLater(
        client.get<dynamic>('/x', auth: false),
        throwsA(
          isA<RateLimitFailure>().having(
            (f) => f.message,
            'message',
            rateLimitFriendlyMessage,
          ),
        ),
      );
      expect(adapter.requests, hasLength(2));
    });

    test('GET with a long Retry-After fails at once', () async {
      final client = build([_json(429, _limited, retryAfter: '600')]);
      await expectLater(
        client.get<dynamic>('/x', auth: false),
        throwsA(isA<RateLimitFailure>()),
      );
      expect(adapter.requests, hasLength(1));
      expect(slept, isEmpty);
    });

    test('POST/PATCH/DELETE are never retried', () async {
      final client = build([
        _json(429, _limited, retryAfter: '1'),
        _json(429, _limited, retryAfter: '1'),
        _json(429, _limited, retryAfter: '1'),
      ]);
      await expectLater(
        client.post<dynamic>('/x', auth: false),
        throwsA(isA<RateLimitFailure>()),
      );
      await expectLater(
        client.patch<dynamic>('/x', auth: false),
        throwsA(isA<RateLimitFailure>()),
      );
      await expectLater(
        client.delete<dynamic>('/x', auth: false),
        throwsA(isA<RateLimitFailure>()),
      );
      expect(adapter.requests, hasLength(3));
      expect(slept, isEmpty);
    });

    test('a specific 429 reason is shown as is', () async {
      const otp =
          'Too many OTP requests for this number. Please try again later.';
      final client = build([
        _json(429, {'success': false, 'message': otp}),
      ]);
      await expectLater(
        client.post<dynamic>('/otp', auth: false),
        throwsA(
          isA<RateLimitFailure>().having((f) => f.message, 'message', otp),
        ),
      );
    });
  });
}
