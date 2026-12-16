import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:food_user_application/core/services/haptic_service.dart';

/// Asks the rider why they are declining an order offer.
Future<String?> showDeclineReasonSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _DeclineReasonSheet(),
  );
}

class _DeclineReasonSheet extends StatefulWidget {
  const _DeclineReasonSheet();

  @override
  State<_DeclineReasonSheet> createState() => _DeclineReasonSheetState();
}

class _DeclineReasonSheetState extends State<_DeclineReasonSheet> {
  static const _otherReason = 'Other';
  static const _reasons = [
    'Too far from my location',
    'Vehicle/bike issue',
    'Already have another order',
    'Payout too low',
    _otherReason,
  ];
  static const _maxReasonLength = 300;

  final TextEditingController _otherController = TextEditingController();
  String? _selected;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  String? get _reason {
    if (_selected == null) return null;
    if (_selected != _otherReason) return _selected;
    final typed = _otherController.text.trim();
    return typed.isEmpty ? null : typed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);
    final subTextColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
    final reason = _reason;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            margin: EdgeInsets.all(12.w),
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(28.r),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Decline this order?',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'It will be offered to another rider. Tell us why you are declining.',
                    style: TextStyle(fontSize: 13.sp, color: subTextColor),
                  ),
                  SizedBox(height: 16.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (final r in _reasons)
                        ChoiceChip(
                          label: Text(r),
                          selected: _selected == r,
                          showCheckmark: false,
                          selectedColor: theme.primaryColor,
                          labelStyle: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: _selected == r ? Colors.white : textColor,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18.r),
                            side: BorderSide(
                              color: _selected == r
                                  ? theme.primaryColor
                                  : Colors.grey[300]!,
                            ),
                          ),
                          onSelected: (_) {
                            HapticService.light();
                            setState(() => _selected = r);
                          },
                        ),
                    ],
                  ),
                  if (_selected == _otherReason) ...[
                    SizedBox(height: 12.h),
                    TextField(
                      controller: _otherController,
                      autofocus: true,
                      maxLength: _maxReasonLength,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(fontSize: 14.sp, color: textColor),
                      decoration: InputDecoration(
                        hintText: 'Describe the reason',
                        hintStyle: TextStyle(
                          fontSize: 13.sp,
                          color: subTextColor,
                        ),
                        contentPadding: EdgeInsets.all(12.r),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            side: BorderSide(color: Colors.grey[300]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                          ),
                          child: Text(
                            'Keep order',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: reason == null
                              ? null
                              : () => Navigator.of(context).pop(reason),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: theme.primaryColor
                                .withValues(alpha: 0.4),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                          ),
                          child: Text(
                            'Decline',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
