import 'package:flutter/material.dart';

/// Width breakpoints used across the app.
class Breakpoints {
  Breakpoints._();

  static const double compact = 600;
  static const double medium = 1024;

  /// Default max width for forms, auth and detail pages.
  static const double formMaxWidth = 600;

  /// Default max width for content-heavy pages (lists, dashboards).
  static const double contentMaxWidth = 840;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  bool get isCompact => screenWidth < Breakpoints.compact;
  bool get isMedium =>
      screenWidth >= Breakpoints.compact && screenWidth <= Breakpoints.medium;
  bool get isExpanded => screenWidth > Breakpoints.medium;
}

/// Number of grid columns for a given available width, so that each tile is at
/// least [minTileWidth] wide.
int adaptiveColumnCount(
  double availableWidth, {
  double minTileWidth = 160,
  int min = 1,
  int max = 6,
}) {
  final count = (availableWidth / minTileWidth).floor();
  return count.clamp(min, max);
}

/// Centers [child] horizontally and limits its width to [maxWidth].
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.formMaxWidth,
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

/// Max height for modal bottom sheets (90% of the screen).
double sheetMaxHeight(BuildContext context) =>
    MediaQuery.sizeOf(context).height * 0.9;
