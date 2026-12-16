import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/core/providers/core_providers.dart';
import 'package:food_user_application/core/storage/token_storage.dart';
import 'package:food_user_application/features/bulk_menu/data/bulk_menu_repository.dart';
import 'package:food_user_application/features/bulk_menu/domain/bulk_menu_models.dart';
import 'package:food_user_application/features/bulk_menu/presentation/controllers/bulk_menu_controller.dart';

/// No secure storage in unit tests: never a token.
class _NoTokens extends TokenStorage {
  _NoTokens() : super(const FlutterSecureStorage());

  @override
  Future<String?> get accessToken async => null;

  @override
  Future<String?> get refreshToken async => null;

  @override
  Future<void> clear() async {}
}

/// Answers every request with [respond]; remembers the last request.
class _Fake implements HttpClientAdapter {
  _Fake(this.respond);

  ResponseBody Function(RequestOptions options) respond;
  RequestOptions? last;
  List<int> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    sent = [];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        sent.addAll(chunk);
      }
    }
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, int status) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

final _validateData = {
  'jobId': '665f1c2a9b1e8a0012345678',
  'jobCode': 'IMP-LX2ABC12F3',
  'entity': 'both',
  'restaurantId': '665f00000000000000000001',
  'summary': {
    'food': {'total': 4, 'valid': 2, 'invalid': 2, 'duplicates': 1},
    'addon': {'total': 2, 'valid': 1, 'invalid': 1},
    'images': {'referenced': 3},
    'fileName': 'menu.xlsx',
  },
  'rows': [
    {
      'entityType': 'food',
      'rowNumber': 2,
      'code': 'F1',
      'name': 'Paneer Tikka',
      'status': 'pending',
      'errorCode': '',
      'errorMessage': '',
      'warnings': [
        'A food with the same name already exists in this category for this restaurant.',
      ],
      'duplicate': 'existing',
    },
    {
      'entityType': 'food',
      'rowNumber': 3,
      'code': 'F2',
      'name': 'Dal',
      'status': 'pending',
      'errorCode': '',
      'errorMessage': '',
      'warnings': [],
      'duplicate': '',
    },
    {
      'entityType': 'food',
      'rowNumber': 4,
      'code': 'F3',
      'name': '',
      'status': 'invalid',
      'errorCode': 'MISSING_NAME',
      'errorMessage': 'name is required | price must be greater than 0',
      'warnings': [],
      'duplicate': '',
    },
    {
      'entityType': 'addon',
      'rowNumber': 2,
      'code': 'A1',
      'name': 'Cheese',
      'status': 'invalid',
      'errorCode': 'ADDON_DUPLICATE',
      'errorMessage': 'Add-on already exists',
      'warnings': [],
      'duplicate': '',
    },
  ],
};

void main() {
  group('models', () {
    test('validate response parses summary and rows', () {
      final v = BulkValidation.fromJson(_validateData);
      expect(v.jobId, '665f1c2a9b1e8a0012345678');
      expect(v.jobCode, 'IMP-LX2ABC12F3');
      expect(v.entity, BulkEntity.both);
      expect(v.summary.food.total, 4);
      expect(v.summary.food.valid, 2);
      expect(v.summary.food.invalid, 2);
      expect(v.summary.food.duplicates, 1);
      // The server sends no `duplicates` for add-ons.
      expect(v.summary.addon.duplicates, 0);
      expect(v.summary.addon.valid, 1);
      expect(v.summary.imagesReferenced, 3);
      expect(v.summary.fileName, 'menu.xlsx');
      expect(v.summary.validTotal, 3);
      expect(v.summary.canImport, isTrue);

      expect(v.rows, hasLength(4));
      final dup = v.rows.first;
      expect(dup.isDuplicate, isTrue);
      expect(dup.isInvalid, isFalse);
      expect(dup.warnings, hasLength(1));
      final bad = v.rows[2];
      expect(bad.isInvalid, isTrue);
      expect(bad.errorCode, 'MISSING_NAME');
      expect(bad.errorMessage, contains('name is required'));
      expect(v.rows.last.isAddon, isTrue);
    });

    test('nothing valid means nothing to import', () {
      final v = BulkValidation.fromJson({
        'jobId': 'x',
        'summary': {
          'food': {'total': 2, 'valid': 0, 'invalid': 2, 'duplicates': 0},
          'addon': {'total': 0, 'valid': 0, 'invalid': 0},
        },
        'rows': [],
      });
      expect(v.summary.canImport, isFalse);
    });

    test('missing / odd fields fall back safely', () {
      final v = BulkValidation.fromJson({'jobId': 'x', 'summary': null});
      expect(v.summary.rowsTotal, 0);
      expect(v.rows, isEmpty);
      expect(v.entity, BulkEntity.food);
      final s = BulkImportStatus.fromJson({
        'jobId': 'x',
        'status': 'processing',
        'progress': {
          'food': {'total': '5', 'done': 2.0},
        },
      });
      expect(s.progress.food.total, 5);
      expect(s.progress.food.done, 2);
      expect(s.progress.addon.total, 0);
      expect(s.rows, isNull);
    });

    test('status while running has no rows; finished has rows', () {
      final running = BulkImportStatus.fromJson({
        'jobId': 'j',
        'jobCode': 'IMP-1',
        'entity': 'both',
        'status': 'processing',
        'progress': {
          'food': {'total': 2, 'done': 1},
          'addon': {'total': 1, 'done': 0},
        },
        'counters': {'imported': 1, 'skipped': 0, 'failed': 0},
        'validation': _validateData['summary'],
        'error': '',
      });
      expect(running.isFinished, isFalse);
      expect(running.rows, isNull);
      expect(running.counters.imported, 1);
      expect(running.validation.food.total, 4);

      final done = BulkImportStatus.fromJson({
        'jobId': 'j',
        'status': 'completed',
        'progress': {
          'food': {'total': 2, 'done': 2},
          'addon': {'total': 1, 'done': 1},
        },
        'counters': {'imported': 1, 'skipped': 1, 'failed': 1},
        'error': '',
        'rows': [
          {'entityType': 'food', 'rowNumber': 2, 'status': 'skipped'},
          {'entityType': 'food', 'rowNumber': 3, 'status': 'success'},
          {
            'entityType': 'food',
            'rowNumber': 4,
            'status': 'invalid',
            'errorMessage': 'name is required',
          },
          {
            'entityType': 'addon',
            'rowNumber': 3,
            'status': 'failed',
            'errorMessage': 'Image could not be processed: timeout',
          },
        ],
      });
      expect(done.isFinished, isTrue);
      expect(done.isFailed, isFalse);
      expect(done.rows, hasLength(4));
      expect(done.rows!.where((r) => r.notImported), hasLength(3));
      expect(done.progress.fraction, 1.0);

      final failed = BulkImportStatus.fromJson({
        'status': 'failed',
        'error': 'Redis down',
      });
      expect(failed.isFinished, isTrue);
      expect(failed.isFailed, isTrue);
      expect(failed.error, 'Redis down');
    });

    test('progress maths', () {
      const none = BulkProgress();
      expect(none.fraction, 0);
      expect(none.percent, 0);

      const p = BulkProgress(
        food: BulkProgressPart(total: 3, done: 1),
        addon: BulkProgressPart(total: 1, done: 1),
      );
      expect(p.total, 4);
      expect(p.done, 2);
      expect(p.fraction, 0.5);
      expect(p.percent, 50);

      const third = BulkProgress(food: BulkProgressPart(total: 3, done: 1));
      expect(third.percent, 33);

      // done can never push the bar past 100%.
      const over = BulkProgress(food: BulkProgressPart(total: 2, done: 5));
      expect(over.fraction, 1.0);
    });

    test('picked file checks', () {
      expect(checkPickedFile('menu.xlsx', 1000), isNull);
      expect(checkPickedFile('MENU.XLSX', 1000), isNull);
      expect(checkPickedFile('menu.xls', 1000), contains('.xlsx'));
      expect(checkPickedFile('menu.csv', 1000), contains('.xlsx'));
      expect(checkPickedFile('menu.xlsx', 0), contains('empty'));
      expect(checkPickedFile('menu.xlsx', kBulkMaxFileBytes), isNull);
      expect(
        checkPickedFile('menu.xlsx', kBulkMaxFileBytes + 1),
        contains('10 MB'),
      );
    });
  });

  group('repository through the app Dio', () {
    late _Fake fake;
    late ProviderContainer container;
    late BulkMenuRepository repo;

    setUp(() {
      fake = _Fake((_) => _json({'success': true, 'data': null}, 200));
      container = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(_NoTokens())],
      );
      final dio = container.read(dioProvider)..httpClientAdapter = fake;
      repo = BulkMenuRepository(dio);
    });

    tearDown(() => container.dispose());

    test('template bytes pass the unwrap interceptor untouched', () async {
      final xlsx = Uint8List.fromList([0x50, 0x4b, 0x03, 0x04, 1, 2, 3]);
      fake.respond = (_) => ResponseBody.fromBytes(
        xlsx,
        200,
        headers: {
          Headers.contentTypeHeader: [
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ],
        },
      );
      final bytes = await repo.downloadTemplate(BulkEntity.both, full: true);
      expect(bytes, xlsx);
      expect(fake.last!.path, '/food/restaurant/bulk-menu/template');
      expect(fake.last!.queryParameters, {'entity': 'both', 'full': '1'});
      expect(fake.last!.responseType, ResponseType.bytes);
    });

    test(
      'template error body (bytes) still gives the server message',
      () async {
        fake.respond = (_) => _json({
          'success': false,
          'message': 'entity must be one of: food, addon, both.',
          'code': 'INVALID_ENTITY',
        }, 400);
        await expectLater(
          repo.downloadTemplate(BulkEntity.food),
          throwsA(
            isA<BulkMenuException>()
                .having((e) => e.message, 'message', contains('entity must be'))
                .having((e) => e.code, 'code', 'INVALID_ENTITY')
                .having((e) => e.statusCode, 'status', 400),
          ),
        );
      },
    );

    test('validate sends one multipart field "file" and parses data', () async {
      fake.respond = (_) => _json({
        'success': true,
        'message': 'File validated',
        'data': _validateData,
      }, 200);
      final v = await repo.validate(
        entity: BulkEntity.both,
        bytes: Uint8List.fromList(utf8.encode('PK-fake')),
        fileName: 'menu.xlsx',
      );
      expect(v.jobId, '665f1c2a9b1e8a0012345678');
      expect(fake.last!.method, 'POST');
      expect(fake.last!.path, '/food/restaurant/bulk-menu/validate');
      expect(fake.last!.queryParameters, {'entity': 'both'});
      expect(fake.last!.receiveTimeout, const Duration(minutes: 5));
      final form = fake.last!.data as FormData;
      expect(form.fields, isEmpty);
      expect(form.files, hasLength(1));
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'menu.xlsx');
    });

    test('validate file-level error keeps message and code', () async {
      fake.respond = (_) => _json({
        'success': false,
        'message': 'Sheet "Foods" is missing columns: name, foodType.',
        'code': 'MISSING_COLUMNS',
      }, 400);
      await expectLater(
        repo.validate(
          entity: BulkEntity.food,
          bytes: Uint8List(4),
          fileName: 'menu.xlsx',
        ),
        throwsA(
          isA<BulkMenuException>()
              .having((e) => e.code, 'code', 'MISSING_COLUMNS')
              .having((e) => e.message, 'message', contains('missing columns')),
        ),
      );
    });

    test('413 without JSON says the Excel file is too large', () async {
      fake.respond = (_) => ResponseBody.fromString(
        '<html>413 Request Entity Too Large</html>',
        413,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      );
      await expectLater(
        repo.validate(
          entity: BulkEntity.food,
          bytes: Uint8List(4),
          fileName: 'menu.xlsx',
        ),
        throwsA(
          isA<BulkMenuException>().having(
            (e) => e.message,
            'message',
            'The Excel file is too large (max 10 MB).',
          ),
        ),
      );
    });

    test('start posts duplicateMode; 409 / 410 are recognised', () async {
      fake.respond = (_) => _json({
        'success': true,
        'message': 'Import started',
        'data': {
          'jobId': 'j1',
          'jobCode': 'IMP-1',
          'status': 'queued',
          'executor': 'inline',
        },
      }, 202);
      final started = await repo.start(
        'j1',
        duplicateMode: DuplicateMode.createAnyway,
      );
      expect(started.status, 'queued');
      expect(fake.last!.path, '/food/restaurant/bulk-menu/imports/j1/start');
      expect(jsonDecode(utf8.decode(fake.sent)), {
        'duplicateMode': 'createAnyway',
      });

      fake.respond = (_) => _json({
        'success': false,
        'message': 'This import was already started.',
      }, 409);
      await expectLater(
        repo.start('j1'),
        throwsA(
          isA<BulkMenuException>().having(
            (e) => e.isAlreadyStarted,
            'already started',
            isTrue,
          ),
        ),
      );

      fake.respond = (_) => _json({
        'success': false,
        'message':
            'The validated package expired. Upload and validate it again.',
      }, 410);
      await expectLater(
        repo.start('j1'),
        throwsA(
          isA<BulkMenuException>()
              .having((e) => e.isExpired, 'expired', isTrue)
              .having((e) => e.message, 'message', contains('expired')),
        ),
      );
    });

    test('status reads the job', () async {
      fake.respond = (_) => _json({
        'success': true,
        'message': 'Import status fetched',
        'data': {
          'jobId': 'j1',
          'status': 'processing',
          'progress': {
            'food': {'total': 4, 'done': 1},
            'addon': {'total': 0, 'done': 0},
          },
          'counters': {'imported': 1, 'skipped': 0, 'failed': 0},
        },
      }, 200);
      final s = await repo.status('j1');
      expect(fake.last!.path, '/food/restaurant/bulk-menu/imports/j1');
      expect(s.progress.percent, 25);
      expect(s.isFinished, isFalse);
    });
  });
}
