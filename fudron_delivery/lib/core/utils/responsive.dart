import 'package:flutter/material.dart';

/// Width breakpoints (logical px) used across the app.
class Breakpoints {
  Breakpoints._();

  static const double medium = 600;
  static const double expanded = 1024;

  /// Default max width for forms / detail pages on wide screens.
  static const double contentMaxWidth = 640;

  /// Max width for dialogs / full-screen overlay cards on wide screens.
  static const double dialogMaxWidth = 520;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  bool get isCompact => screenWidth < Breakpoints.medium;
  bool get isMedium =>
      screenWidth >= Breakpoints.medium && screenWidth <= Breakpoints.expanded;
  bool get isExpanded => screenWidth > Breakpoints.expanded;

  bool get isLandscape =>
      MediaQuery.orientationOf(this) == Orientation.landscape;

  /// Horizontal padding for a full-width scrollable page: at least [base],
  /// growing on wide screens so the content is centered and no wider than
  /// [maxWidth].
  double centeredHPadding(
    double base, {
    double maxWidth = Breakpoints.contentMaxWidth,
  }) {
    final extra = (screenWidth - maxWidth) / 2;
    return extra > base ? extra : base;
  }
}

/// Centers [child] horizontally and caps its width at [maxWidth].
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.contentMaxWidth,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
