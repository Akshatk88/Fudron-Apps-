import 'package:flutter/widgets.dart';

/// The single place that controls font sizes across the whole app.
class AppFontSize {
  const AppFontSize._();

  /// Whole-app text multiplier. 1.0 = the sizes below exactly as written; 1.1
  /// makes all text 10% larger, 0.9 makes it 10% smaller.
  static const double scale = 1.0;

  // Size tokens (logical px, before [scale])

  /// 9 — tiny badges.
  static const double micro = 9;

  /// 10 — captions.
  static const double xxs = 10;

  /// 10.5
  static const double xxsH = 10.5;

  /// 11 — small labels.
  static const double xs = 11;

  /// 11.5
  static const double xsH = 11.5;

  /// 12 — secondary text.
  static const double s = 12;

  /// 12.5
  static const double sH = 12.5;

  /// 13 — compact body.
  static const double sm = 13;

  /// 13.5
  static const double smH = 13.5;

  /// 14 — body.
  static const double m = 14;

  /// 14.5
  static const double mH = 14.5;

  /// 15 — emphasised body.
  static const double ml = 15;

  /// 15.5
  static const double mlH = 15.5;

  /// 16 — large body, buttons.
  static const double l = 16;

  /// 17
  static const double lH = 17;

  /// 18 — small headings, app-bar titles.
  static const double xl = 18;

  /// 19
  static const double xlH = 19;

  /// 20 — headings.
  static const double xxl = 20;

  /// 22 — section titles.
  static const double h2 = 22;

  /// 24
  static const double h2Plus = 24;

  /// 26
  static const double h1Minus = 26;

  /// 28 — screen titles.
  static const double h1 = 28;

  /// 32 — display numbers.
  static const double display = 32;

  // Lock

  /// The scaler every piece of text uses: exactly [scale], never the device's.
  static const TextScaler textScaler = TextScaler.linear(scale);

  static Widget lock(BuildContext context, Widget child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: child,
    );
  }
}
