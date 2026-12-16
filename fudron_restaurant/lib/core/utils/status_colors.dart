import 'package:flutter/material.dart';

class StatusColors {
  StatusColors._();

  /// Green text/icon colour for approved / successful states.
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFE9FBEF);
  static const Color successBorder = Color(0xFF86EFAC);

  /// Amber text/icon colour for pending / under-review states.
  static const Color pending = Color(0xFFB7791F);
  static const Color pendingBg = Color(0xFFFFF4CC);
  static const Color pendingBorder = Color(0xFFF2C94C);

  /// Red text/icon colour for rejected / failed / cancelled states.
  static const Color failed = Color(0xFFDC2626);
  static const Color failedBg = Color(0xFFFFEEEE);
  static const Color failedBorder = Color(0xFFFCA5A5);

  /// Same as [statusColor]; handy where a local is already named `statusColor`.
  static Color of(String? status, {Color fallback = Colors.grey}) =>
      statusColor(status, fallback: fallback);

  /// Light background matching a foreground [color]: the soft green / yellow /
  /// red for the three status colours above, else [color] at [alpha].
  static Color bgFor(Color color, {double alpha = 0.1}) {
    if (color == success) return successBg;
    if (color == pending) return pendingBg;
    if (color == failed) return failedBg;
    return color.withValues(alpha: alpha);
  }

  /// Same as [statusBgColor].
  static Color bgOf(String? status, {Color? fallback}) =>
      statusBgColor(status, fallback: fallback);
}

enum StatusTone { success, pending, failed }

const _successWords = {
  'approved',
  'success',
  'successful',
  'succeeded',
  'completed',
  'complete',
  'paid',
  'delivered',
  'verified',
  'active',
  'resolved',
  'settled',
  'credited',
  'running',
  'accepted',
  'done',
};

const _pendingWords = {
  'pending',
  'under_review',
  'in_review',
  'review',
  'reviewing',
  'awaiting',
  'awaiting_approval',
  'pending_approval',
  'requested',
  'submitted',
  'processing',
  'in_progress',
  'open',
  'initiated',
};

const _failedWords = {
  'rejected',
  'declined',
  'failed',
  'failure',
  'cancelled',
  'canceled',
  'refused',
};

/// Classifies a status string ("Under review", "PAYMENT_FAILED", "pending") or
/// returns null when it isn't one of the known review/payment states.
StatusTone? statusTone(String? status) {
  final s = (status ?? '').trim().toLowerCase().replaceAll(
    RegExp(r'[\s\-]+'),
    '_',
  );
  if (s.isEmpty) return null;
  if (_failedWords.contains(s)) return StatusTone.failed;
  if (_pendingWords.contains(s)) return StatusTone.pending;
  if (_successWords.contains(s)) return StatusTone.success;
  // Compound values like "payment_failed" / "approval_pending".
  final parts = s.split('_');
  if (parts.any(_failedWords.contains)) return StatusTone.failed;
  if (parts.any(_pendingWords.contains)) return StatusTone.pending;
  if (parts.any(_successWords.contains)) return StatusTone.success;
  return null;
}

/// Foreground (text / icon / border) colour for [status].
Color statusColor(String? status, {Color fallback = Colors.grey}) {
  return switch (statusTone(status)) {
    StatusTone.success => StatusColors.success,
    StatusTone.pending => StatusColors.pending,
    StatusTone.failed => StatusColors.failed,
    null => fallback,
  };
}

/// Light background colour for a chip / banner showing [status].
Color statusBgColor(String? status, {Color? fallback}) {
  return switch (statusTone(status)) {
    StatusTone.success => StatusColors.successBg,
    StatusTone.pending => StatusColors.pendingBg,
    StatusTone.failed => StatusColors.failedBg,
    null => fallback ?? Colors.grey.withValues(alpha: 0.12),
  };
}
