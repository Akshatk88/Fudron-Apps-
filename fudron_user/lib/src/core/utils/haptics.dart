import 'package:flutter/services.dart';

class Haptics {
  Haptics._();

  /// Instant tactile acknowledgement for a tap — buttons, +/-, opening a
  /// screen.
  static void light() => HapticFeedback.lightImpact();

  /// A slightly stronger pulse for an action that just meaningfully changed
  /// state — item landed in the cart, favorite toggled, checkout completed.
  static void medium() => HapticFeedback.mediumImpact();

  /// Reserved for the big positive moments (order placed, payment success).
  static void success() => HapticFeedback.mediumImpact();

  /// Rejection / validation failure.
  static void error() => HapticFeedback.heavyImpact();
}
