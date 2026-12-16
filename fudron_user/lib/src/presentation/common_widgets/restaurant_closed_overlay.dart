import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/utils/localizations.dart';
import '../../data/models/restaurant_model.dart';

/// Shared Zomato-style "closed restaurant" treatment.
class RestaurantClosedStyle {
  RestaurantClosedStyle._();

  static const Color pillColor = Color(0xE618181B); // #18181B @ ~90%
  static const Color scrimColor = Color(0x4D000000); // ~30% black

  static const ColorFilter greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  /// "Opens at 6:30 PM", or '' when no opening time is known.
  static String opensAtText(RestaurantModel? r) {
    if (r == null || r.isOpen || r.opensAt.isEmpty) return '';
    final parts = r.closedLabel.split(' · ');
    return parts.length > 1 ? parts.last : '';
  }

  /// Muted (but readable) colour for the name of a closed restaurant.
  static Color mutedName(bool isDark) =>
      isDark ? const Color(0xFF9CA3AF) : const Color(0xFF4B5563);

  /// Grey colour for secondary text / neutralised badges on closed cards.
  static Color mutedSecondary(bool isDark) =>
      isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);

  /// Name colour helper: [openColor] when open, muted grey when closed.
  static Color nameColor(bool isOpen, bool isDark, Color openColor) =>
      isOpen ? openColor : mutedName(isDark);
}

/// Wraps a restaurant image.
class ClosedImage extends StatelessWidget {
  final bool closed;
  final Widget child;
  final String opensAtText;
  final bool showLabel;

  const ClosedImage({
    super.key,
    required this.closed,
    required this.child,
    this.opensAtText = '',
    this.showLabel = true,
  });

  /// Convenience constructor reading state from a restaurant.
  factory ClosedImage.forRestaurant({
    Key? key,
    required RestaurantModel? restaurant,
    required Widget child,
    bool showLabel = true,
  }) {
    return ClosedImage(
      key: key,
      closed: restaurant != null && !restaurant.isOpen,
      opensAtText: RestaurantClosedStyle.opensAtText(restaurant),
      showLabel: showLabel,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!closed) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ColorFiltered(
          colorFilter: RestaurantClosedStyle.greyscale,
          child: child,
        ),
        const Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: RestaurantClosedStyle.scrimColor),
          ),
        ),
        if (showLabel)
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, c) {
                  final small = c.maxWidth < 90 || c.maxHeight < 90;
                  return small
                      ? const _ClosedStrip()
                      : Center(child: ClosedPill(opensAtText: opensAtText));
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Rounded dark pill: "CLOSED" + optional "Opens at …".
class ClosedPill extends StatelessWidget {
  final String opensAtText;
  const ClosedPill({super.key, this.opensAtText = ''});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: RestaurantClosedStyle.pillColor,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.commonClosedCaps,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            if (opensAtText.isNotEmpty) ...[
              SizedBox(height: 1.h),
              Text(
                opensAtText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFFD4D4D8),
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClosedStrip extends StatelessWidget {
  const _ClosedStrip();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 2.h),
        color: RestaurantClosedStyle.pillColor,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.l10n.commonClosed,
            maxLines: 1,
            style: TextStyle(
              color: Colors.white,
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small grey "Currently closed · Opens at …" line for under the name.
class ClosedStatusLine extends StatelessWidget {
  final RestaurantModel restaurant;
  final double? fontSize;
  const ClosedStatusLine({super.key, required this.restaurant, this.fontSize});

  @override
  Widget build(BuildContext context) {
    if (restaurant.isOpen) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.schedule_rounded,
          size: (fontSize ?? 11.sp) + 1,
          color: color,
        ),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            restaurant.closedLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: fontSize ?? 11.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Sorts open restaurants before closed ones, keeping relative order.
List<T> sortOpenFirst<T>(List<T> items, bool Function(T) isOpen) {
  final open = <T>[];
  final closed = <T>[];
  for (final i in items) {
    (isOpen(i) ? open : closed).add(i);
  }
  return [...open, ...closed];
}
