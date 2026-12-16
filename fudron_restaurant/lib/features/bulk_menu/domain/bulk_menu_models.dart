/// Models for the bulk menu import (`/food/restaurant/bulk-menu/*`): one Excel
/// file (.xlsx) whose rows carry image links.
library;

/// What the Excel file holds — the `entity` query parameter.
enum BulkEntity {
  food('food', 'Foods'),
  addon('addon', 'Add-ons'),
  both('both', 'Both');

  const BulkEntity(this.value, this.label);

  final String value;
  final String label;

  static BulkEntity fromValue(String? raw) => BulkEntity.values.firstWhere(
    (e) => e.value == raw,
    orElse: () => BulkEntity.food,
  );
}

/// How rows that duplicate an existing food (or another row) are handled.
enum DuplicateMode {
  skip('skip'),
  createAnyway('createAnyway');

  const DuplicateMode(this.value);

  final String value;
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}

String _str(dynamic v) => v == null ? '' : v.toString();

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

/// `summary.food` / `summary.addon` of the validate response.
class BulkSheetCount {
  const BulkSheetCount({
    this.total = 0,
    this.valid = 0,
    this.invalid = 0,
    this.duplicates = 0,
  });

  factory BulkSheetCount.fromJson(dynamic json) {
    final m = _map(json);
    return BulkSheetCount(
      total: _int(m['total']),
      valid: _int(m['valid']),
      invalid: _int(m['invalid']),
      duplicates: _int(m['duplicates']),
    );
  }

  final int total;
  final int valid;
  final int invalid;
  final int duplicates;
}

class BulkSummary {
  const BulkSummary({
    this.food = const BulkSheetCount(),
    this.addon = const BulkSheetCount(),
    this.imagesReferenced = 0,
    this.fileName = '',
  });

  factory BulkSummary.fromJson(dynamic json) {
    final m = _map(json);
    return BulkSummary(
      food: BulkSheetCount.fromJson(m['food']),
      addon: BulkSheetCount.fromJson(m['addon']),
      imagesReferenced: _int(_map(m['images'])['referenced']),
      fileName: _str(m['fileName']),
    );
  }

  final BulkSheetCount food;
  final BulkSheetCount addon;
  final int imagesReferenced;
  final String fileName;

  int get validTotal => food.valid + addon.valid;
  int get invalidTotal => food.invalid + addon.invalid;
  int get duplicatesTotal => food.duplicates + addon.duplicates;
  int get rowsTotal => food.total + addon.total;

  /// The server refuses to start (400) when nothing is importable.
  bool get canImport => validTotal > 0;
}

/// One row result.
class BulkRow {
  const BulkRow({
    required this.entityType,
    required this.rowNumber,
    this.code = '',
    this.name = '',
    this.status = '',
    this.errorCode = '',
    this.errorMessage = '',
    this.warnings = const [],
    this.duplicate = '',
  });

  factory BulkRow.fromJson(Map<String, dynamic> m) {
    final warnings = m['warnings'];
    return BulkRow(
      entityType: _str(m['entityType']),
      rowNumber: _int(m['rowNumber']),
      code: _str(m['code']),
      name: _str(m['name']),
      status: _str(m['status']),
      errorCode: _str(m['errorCode']),
      errorMessage: _str(m['errorMessage']),
      warnings: warnings is List
          ? warnings.map((e) => e.toString()).toList()
          : const [],
      duplicate: _str(m['duplicate']),
    );
  }

  static List<BulkRow> listFromJson(dynamic json) => json is List
      ? json
            .whereType<Map>()
            .map((e) => BulkRow.fromJson(Map<String, dynamic>.from(e)))
            .toList()
      : const [];

  /// `food` | `addon`.
  final String entityType;

  /// The Excel row number (header is row 1).
  final int rowNumber;
  final String code;
  final String name;
  final String status;
  final String errorCode;
  final String errorMessage;
  final List<String> warnings;

  /// `existing` (already on the menu) | `in_file` (repeated row) | ''.
  final String duplicate;

  bool get isAddon => entityType == 'addon';
  bool get isInvalid => status == 'invalid';
  bool get isDuplicate => duplicate.isNotEmpty;
  bool get isSuccess => status == 'success';
  bool get isSkipped => status == 'skipped';
  bool get isFailed => status == 'failed';

  bool get notImported => isInvalid || isFailed || isSkipped;
}

/// `POST /bulk-menu/validate` -> `data`.
class BulkValidation {
  const BulkValidation({
    required this.jobId,
    this.jobCode = '',
    this.entity = BulkEntity.food,
    this.summary = const BulkSummary(),
    this.rows = const [],
  });

  factory BulkValidation.fromJson(dynamic json) {
    final m = _map(json);
    return BulkValidation(
      jobId: _str(m['jobId']),
      jobCode: _str(m['jobCode']),
      entity: BulkEntity.fromValue(_str(m['entity'])),
      summary: BulkSummary.fromJson(m['summary']),
      rows: BulkRow.listFromJson(m['rows']),
    );
  }

  final String jobId;
  final String jobCode;
  final BulkEntity entity;
  final BulkSummary summary;
  final List<BulkRow> rows;
}

class BulkProgressPart {
  const BulkProgressPart({this.total = 0, this.done = 0});

  factory BulkProgressPart.fromJson(dynamic json) {
    final m = _map(json);
    return BulkProgressPart(total: _int(m['total']), done: _int(m['done']));
  }

  final int total;
  final int done;
}

/// `progress.food` / `progress.addon`: totals are the VALID rows only.
class BulkProgress {
  const BulkProgress({
    this.food = const BulkProgressPart(),
    this.addon = const BulkProgressPart(),
  });

  factory BulkProgress.fromJson(dynamic json) {
    final m = _map(json);
    return BulkProgress(
      food: BulkProgressPart.fromJson(m['food']),
      addon: BulkProgressPart.fromJson(m['addon']),
    );
  }

  final BulkProgressPart food;
  final BulkProgressPart addon;

  int get total => food.total + addon.total;
  int get done => food.done + addon.done;

  /// `(food.done + addon.done) / (food.total + addon.total)`, 0..1.
  double get fraction {
    if (total <= 0) return 0;
    return (done / total).clamp(0.0, 1.0);
  }

  int get percent => (fraction * 100).floor();
}

class BulkCounters {
  const BulkCounters({this.imported = 0, this.skipped = 0, this.failed = 0});

  factory BulkCounters.fromJson(dynamic json) {
    final m = _map(json);
    return BulkCounters(
      imported: _int(m['imported']),
      skipped: _int(m['skipped']),
      failed: _int(m['failed']),
    );
  }

  final int imported;
  final int skipped;

  /// Rows that failed DURING import (e.g. dead image link).
  final int failed;
}

/// `GET /bulk-menu/imports/:jobId` -> `data`.
class BulkImportStatus {
  const BulkImportStatus({
    required this.jobId,
    this.jobCode = '',
    this.status = '',
    this.progress = const BulkProgress(),
    this.counters = const BulkCounters(),
    this.validation = const BulkSummary(),
    this.error = '',
    this.rows,
  });

  factory BulkImportStatus.fromJson(dynamic json) {
    final m = _map(json);
    return BulkImportStatus(
      jobId: _str(m['jobId']),
      jobCode: _str(m['jobCode']),
      status: _str(m['status']),
      progress: BulkProgress.fromJson(m['progress']),
      counters: BulkCounters.fromJson(m['counters']),
      validation: BulkSummary.fromJson(m['validation']),
      error: _str(m['error']),
      rows: m['rows'] is List ? BulkRow.listFromJson(m['rows']) : null,
    );
  }

  final String jobId;
  final String jobCode;

  /// `validated` | `queued` | `processing` | `completed` | `failed`.
  final String status;
  final BulkProgress progress;
  final BulkCounters counters;
  final BulkSummary validation;
  final String error;

  /// Only sent once the job is finished (or with `?includeRows=1`).
  final List<BulkRow>? rows;

  bool get isFinished => status == 'completed' || status == 'failed';
  bool get isFailed => status == 'failed';
}

/// `POST /bulk-menu/imports/:jobId/start` -> `data` (202).
class BulkImportStart {
  const BulkImportStart({
    required this.jobId,
    this.jobCode = '',
    this.status = '',
  });

  factory BulkImportStart.fromJson(dynamic json) {
    final m = _map(json);
    return BulkImportStart(
      jobId: _str(m['jobId']),
      jobCode: _str(m['jobCode']),
      status: _str(m['status']),
    );
  }

  final String jobId;
  final String jobCode;
  final String status;
}
