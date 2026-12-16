import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../branding/app_colors.dart';

/// `showModalBottomSheet` for this app's sheets: the same sheet, but never
/// drawn under the phone's own bottom bar.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  Color? backgroundColor,
  ShapeBorder? shape,
  bool useSafeArea = false,
  bool enableDrag = true,
  bool isDismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: backgroundColor,
    shape: shape,
    useSafeArea: useSafeArea,
    enableDrag: enableDrag,
    isDismissible: isDismissible,
    builder: (sheetContext) =>
        SystemBottomInset(color: backgroundColor, child: builder(sheetContext)),
  );
}

class SystemBottomInset extends StatelessWidget {
  const SystemBottomInset({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final inset = math.max(
      0.0,
      media.viewPadding.bottom - media.viewInsets.bottom,
    );
    if (inset == 0) return child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = (color == null || color == Colors.transparent)
        ? (isDark ? AppColors.surfaceDark : Colors.white)
        : color!;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: inset,
          child: ColoredBox(color: fill),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: inset),
          child: child,
        ),
      ],
    );
  }
}
