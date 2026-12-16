import 'package:flutter/material.dart';

/// One palette for every status chip / badge / banner in the app: approved-ish
/// -> green, pending-ish -> amber (readable), rejected-ish -> red.
class StatusColors {
  StatusColors._();

  static const Color success = Color(0xFF1EA85A);
  static const Color successBg = Color(0xFFE6F6EC);

  // Dark amber text on light yellow — never pale yellow on white.
  static const Color pending = Color(0xFFB7791F);
  static const Color pendingBg = Color(0xFFFFF4CC);

  static const Color error = Color(0xFFE53935);
  static const Color errorBg = Color(0xFFFDECEC);

  static const Color neutral = Color(0xFF757575);

  static bool isSuccess(String s) => const {
    'approved',
    'success',
    'successful',
    'completed',
    'complete',
    'paid',
    'delivered',
    'verified',
    'active',
    'credited',
    'settled',
    'done',
    'resolved',
    'closed',
    'accepted',
  }.contains(_norm(s));

  static bool isPending(String s) => const {
    'pending',
    'under_review',
    'in_review',
    'review',
    'processing',
    'awaiting',
    'awaiting_approval',
    'requested',
    'submitted',
    'open',
    'initiated',
    'in_progress',
    'pending_approval',
    'pending_verification',
  }.contains(_norm(s));

  static bool isFailure(String s) => const {
    'rejected',
    'declined',
    'failed',
    'failure',
    'cancelled',
    'canceled',
    'denied',
    'blocked',
    'expired',
    'reversed',
  }.contains(_norm(s));

  /// Same as [statusColor]; handy where a local variable shadows that name.
  static Color of(String status) => statusColor(status);

  static String _norm(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
}

/// Foreground colour for a status string (text / icon / dot / border).
Color statusColor(String status) {
  if (StatusColors.isSuccess(status)) return StatusColors.success;
  if (StatusColors.isPending(status)) return StatusColors.pending;
  if (StatusColors.isFailure(status)) return StatusColors.error;
  return StatusColors.neutral;
}

/// Matching light background for a status pill.
Color statusBgColor(String status) {
  if (StatusColors.isSuccess(status)) return StatusColors.successBg;
  if (StatusColors.isPending(status)) return StatusColors.pendingBg;
  if (StatusColors.isFailure(status)) return StatusColors.errorBg;
  return const Color(0xFFF1F1F1);
}
