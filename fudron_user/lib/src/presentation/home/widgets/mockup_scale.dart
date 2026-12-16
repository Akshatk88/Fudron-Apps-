import 'package:flutter_screenutil/flutter_screenutil.dart';

/// The home screen is built to a 720px-wide design mockup.
extension MockupScale on num {
  /// A length (size, padding, radius) measured on the mockup.
  double get mk => (this * 375 / 720).w;

  /// A font size measured on the mockup.
  double get mkSp => (this * 375 / 720 * 1.28).sp;
}

double columnWidthMk(int count, {required double pad, required double gap}) =>
    (720 - 2 * pad - (count - 1) * gap) / count;
