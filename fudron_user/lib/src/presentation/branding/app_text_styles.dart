import 'package:flutter/material.dart';

import '../../core/theme/app_font_size.dart';

/// Centralized typography configuration for the app.
class AppTextStyles {
  // We rely on the default theme font family (e.g. Roboto or Inter) but
  // standardize the sizes, weights, and letter spacings.

  // HEADINGS
  static const TextStyle h1 = TextStyle(
    fontSize: AppFontSize.h1,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: AppFontSize.h2Plus,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: AppFontSize.xxl,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle h4 = TextStyle(
    fontSize: AppFontSize.xl,
    fontWeight: FontWeight.w600,
  );

  // BODY TEXT
  static const TextStyle bodyLarge = TextStyle(
    fontSize: AppFontSize.l,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: AppFontSize.m,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: AppFontSize.s,
    fontWeight: FontWeight.normal,
  );

  // COMPONENTS
  static const TextStyle button = TextStyle(
    fontSize: AppFontSize.l,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const TextStyle caption = TextStyle(
    fontSize: AppFontSize.xxs,
    fontWeight: FontWeight.normal,
    letterSpacing: 0.4,
  );
}
