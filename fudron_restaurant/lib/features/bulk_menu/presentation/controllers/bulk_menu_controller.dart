import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/features/addons/presentation/controllers/addon_controller.dart';
import 'package:food_user_application/features/bulk_menu/data/bulk_menu_repository.dart';
import 'package:food_user_application/features/bulk_menu/domain/bulk_menu_models.dart';
import 'package:food_user_application/features/menu_items/presentation/controllers/menu_controller.dart';

/// Where the wizard is: choose a file -> upload/check -> preview -> import
/// (polling) -> result.
enum BulkStep { pick, uploading, preview, importing, result }

const _keep = Object();

class BulkMenuState {
  const BulkMenuState({
    this.step = BulkStep.pick,
    this.entity = BulkEntity.food,
    this.fileName,
    this.fileBytes,
    this.uploadFraction,
    this.validation,
    this.duplicateMode = DuplicateMode.skip,
    this.starting = false,
    this.status,
    this.error,
    this.pollWarning,
    this.pollStopped = false,
  });

  final BulkStep step;
  final BulkEntity entity;

  /// The picked workbook, read into memory as soon as it was picked (the
  /// picker's temporary copy may be gone by the time we upload).
  final String? fileName;
  final Uint8List? fileBytes;

  /// 0..1 while the file is being sent; null once the server is checking it.
  final double? uploadFraction;
  final BulkValidation? validation;
  final DuplicateMode duplicateMode;
  final bool starting;
  final BulkImportStatus? status;

  /// The server's message for the last failed action (shown in a banner).
  final String? error;

  /// A progress check failed; polling continues (or stopped, see
  /// [pollStopped]).
  final String? pollWarning;
  final bool pollStopped;

  bool get hasFile => fileBytes != null && fileName != null;

  BulkMenuState copyWith({
    BulkStep? step,
    BulkEntity? entity,
    Object? fileName = _keep,
    Object? fileBytes = _keep,
    Object? uploadFraction = _keep,
    Object? validation = _keep,
    DuplicateMode? duplicateMode,
    bool? starting,
    Object? status = _keep,
    Object? error = _keep,
    Object? pollWarning = _keep,
    bool? pollStopped,
  }) {
    return BulkMenuState(
      step: step ?? this.step,
      entity: entity ?? this.entity,
      fileName: identical(fileName, _keep)
          ? this.fileName
          : fileName as String?,
      fileBytes: identical(fileBytes, _keep)
          ? this.fileBytes
          : fileBytes as Uint8List?,
      uploadFraction: identical(uploadFraction, _keep)
          ? this.uploadFraction
          : uploadFraction as double?,
      validation: identical(validation, _keep)
          ? this.validation
          : validation as BulkValidation?,
      duplicateMode: duplicateMode ?? this.duplicateMode,
      starting: starting ?? this.starting,
      status: identical(status, _keep)
          ? this.status
          : status as BulkImportStatus?,
      error: identical(error, _keep) ? this.error : error as String?,
      pollWarning: identical(pollWarning, _keep)
          ? this.pollWarning
          : pollWarning as String?,
      pollStopped: pollStopped ?? this.pollStopped,
    );
  }
}

class BulkMenuController extends Notifier<BulkMenuState> {
  static const pollInterval = Duration(seconds: 2);

  /// Consecutive failed progress checks before polling pauses.
  static const _maxPollFailures = 5;

  Timer? _pollTimer;
  int _pollFailures = 0;

  @override
  BulkMenuState build() {
    // autoDispose: leaving the screen disposes this, which stops polling.
    ref.onDispose(_stopPolling);
    return const BulkMenuState();
  }

  BulkMenuRepository get _repo => ref.read(bulkMenuRepositoryProvider);

  void setEntity(BulkEntity entity) {
    if (state.step != BulkStep.pick) return;
    state = state.copyWith(entity: entity, error: null);
  }

  /// Returns an error message when the file can't be used, else null.
  String? setFile(String name, Uint8List bytes) {
    if (state.step != BulkStep.pick) return null;
    final problem = checkPickedFile(name, bytes.length);
    if (problem != null) {
      state = state.copyWith(fileName: null, fileBytes: null, error: problem);
      return problem;
    }
    state = state.copyWith(fileName: name, fileBytes: bytes, error: null);
    return null;
  }

  void rejectFile(String message) {
    if (state.step != BulkStep.pick) return;
    state = state.copyWith(fileName: null, fileBytes: null, error: message);
  }

  void clearFile() {
    if (state.step != BulkStep.pick) return;
    state = state.copyWith(fileName: null, fileBytes: null, error: null);
  }

  void setDuplicateMode(DuplicateMode mode) {
    state = state.copyWith(duplicateMode: mode);
  }

  void clearError() => state = state.copyWith(error: null);

  Future<Uint8List> downloadTemplate({required bool full}) {
    return _repo.downloadTemplate(state.entity, full: full);
  }

  /// Upload + server-side check.
  Future<void> validate() async {
    final bytes = state.fileBytes;
    final name = state.fileName;
    if (bytes == null || name == null || state.step != BulkStep.pick) return;
    state = state.copyWith(
      step: BulkStep.uploading,
      uploadFraction: 0.0,
      error: null,
    );
    try {
      final result = await _repo.validate(
        entity: state.entity,
        bytes: bytes,
        fileName: name,
        onSendProgress: (sent, total) {
          if (!ref.mounted || state.step != BulkStep.uploading) return;
          // Once every byte is sent the server is parsing: indeterminate.
          final f = total > 0 && sent < total ? sent / total : null;
          state = state.copyWith(uploadFraction: f);
        },
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        step: BulkStep.preview,
        validation: result,
        uploadFraction: null,
        duplicateMode: DuplicateMode.skip,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        step: BulkStep.pick,
        uploadFraction: null,
        error: BulkMenuException.from(
          e,
          'The Excel file could not be checked.',
        ).message,
      );
    }
  }

  /// Back from the preview to pick another file (keeps the entity).
  void backToPick() {
    _stopPolling();
    state = BulkMenuState(entity: state.entity);
  }

  Future<void> startImport() async {
    final validation = state.validation;
    if (validation == null || state.starting) return;
    if (!validation.summary.canImport) {
      state = state.copyWith(error: 'There are no valid rows to import.');
      return;
    }
    state = state.copyWith(starting: true, error: null);
    try {
      await _repo.start(validation.jobId, duplicateMode: state.duplicateMode);
      if (!ref.mounted) return;
      _beginPolling(validation.jobId);
    } catch (e) {
      if (!ref.mounted) return;
      final ex = BulkMenuException.from(e, 'The import could not be started.');
      if (ex.isAlreadyStarted) {
        // Already running (or done) on the server: just follow it.
        _beginPolling(validation.jobId);
        return;
      }
      if (ex.isExpired) {
        // The checked file is gone from the server: start over.
        state = BulkMenuState(entity: state.entity, error: ex.message);
        return;
      }
      state = state.copyWith(starting: false, error: ex.message);
    }
  }

  /// "Check again" after polling paused on repeated network errors.
  void resumePolling() {
    final jobId = state.validation?.jobId;
    if (jobId == null || state.step != BulkStep.importing) return;
    _pollFailures = 0;
    state = state.copyWith(pollWarning: null, pollStopped: false);
    _schedulePoll(jobId, Duration.zero);
  }

  void _beginPolling(String jobId) {
    _pollFailures = 0;
    state = state.copyWith(
      step: BulkStep.importing,
      starting: false,
      pollWarning: null,
      pollStopped: false,
    );
    _schedulePoll(jobId, Duration.zero);
  }

  void _schedulePoll(String jobId, Duration delay) {
    _pollTimer?.cancel();
    _pollTimer = Timer(delay, () => _poll(jobId));
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll(String jobId) async {
    if (!ref.mounted) return;
    try {
      final status = await _repo.status(jobId);
      if (!ref.mounted || state.step != BulkStep.importing) return;
      _pollFailures = 0;
      if (status.isFinished) {
        _stopPolling();
        state = state.copyWith(
          step: BulkStep.result,
          status: status,
          pollWarning: null,
        );
        // The new items (pending approval) show up on the menu screens.
        if (status.counters.imported > 0) {
          unawaited(ref.read(menuControllerProvider.notifier).refresh());
          unawaited(ref.read(addonControllerProvider.notifier).refresh());
        }
        return;
      }
      state = state.copyWith(status: status, pollWarning: null);
      _schedulePoll(jobId, pollInterval);
    } catch (e) {
      if (!ref.mounted || state.step != BulkStep.importing) return;
      final ex = BulkMenuException.from(e, 'Could not read the progress.');
      _pollFailures++;
      final fatal = ex.statusCode == 404 || ex.statusCode == 403;
      if (fatal || _pollFailures >= _maxPollFailures) {
        _stopPolling();
        state = state.copyWith(pollWarning: ex.message, pollStopped: true);
        return;
      }
      state = state.copyWith(pollWarning: ex.message);
      _schedulePoll(jobId, pollInterval);
    }
  }
}

/// Client-side check of a picked file against the server's rules: the name must
/// end in .xlsx (multer fileFilter) and it must be at most 10 MB.
String? checkPickedFile(String name, int length) {
  if (!name.toLowerCase().endsWith('.xlsx')) {
    return 'Choose an Excel .xlsx file (.xls and .csv files are not supported).';
  }
  if (length <= 0) return 'The selected file is empty.';
  if (length > kBulkMaxFileBytes) {
    return 'The Excel file is too large (max 10 MB). Split it into smaller files.';
  }
  return null;
}

final bulkMenuControllerProvider =
    NotifierProvider.autoDispose<BulkMenuController, BulkMenuState>(
      BulkMenuController.new,
    );
