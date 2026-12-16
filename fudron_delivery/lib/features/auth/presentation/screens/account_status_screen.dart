import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../application/auth_controller.dart';
import '../../application/auth_state.dart';
import '../widgets/auth_widgets.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// e.g. "05 Dec 2026, 3:30 PM" (local time).
String _dateLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}, '
      '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

class AccountStatusScreen extends ConsumerWidget {
  const AccountStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final pending = authState is AuthPendingApproval ? authState : null;
    final isRejected = pending?.isRejected ?? false;
    final reason = pending?.rejectionReason?.trim() ?? '';
    final message = (pending?.message?.trim().isNotEmpty ?? false)
        ? pending!.message!.trim()
        : isRejected
        ? (reason.isNotEmpty
              ? 'Your account was rejected: $reason'
              : 'Your delivery account was not approved. Please contact support.')
        : 'Your account is pending admin verification. You will be notified once approved.';
    final color = isRejected ? StatusColors.error : StatusColors.pending;
    final rejectedAt = pending?.rejectedAt;
    final canEdit = pending?.rejectedSnapshot != null;

    void reapply({required bool editExisting}) {
      final phone = pending?.phone ?? '';
      if (phone.isEmpty) {
        // No number to re-apply with — start again from login.
        ref.read(authControllerProvider.notifier).logout();
        context.go('/phone-login');
        return;
      }
      ref
          .read(authControllerProvider.notifier)
          .reapply(phone, editExisting: editExisting);
      context.go('/register', extra: phone);
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: context.centeredHPadding(28.w, maxWidth: 520),
              vertical: 24.h,
            ),
            child: Column(
              children: [
                Text(
                  isRejected ? 'DENIED' : 'PENDING',
                  style: TextStyle(
                    fontSize: 13.sp,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Verification Required',
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: AppTheme.lightSecondaryText,
                  ),
                ),
                SizedBox(height: 28.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isRejected
                            ? Icons.error_outline_rounded
                            : Icons.verified_user_outlined,
                        color: color,
                        size: 44.sp,
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        isRejected ? 'Onboarding Denied' : 'Pending Approval',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14.sp, height: 1.5),
                      ),
                      if (isRejected && reason.isNotEmpty) ...[
                        SizedBox(height: 16.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: StatusColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fleet Feedback',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w800,
                                  color: StatusColors.error,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                '"$reason"',
                                style: TextStyle(fontSize: 13.sp),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 28.h),
                if (isRejected) ...[
                  if (rejectedAt != null) ...[
                    Text(
                      'Rejected on ${_dateLabel(rejectedAt)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppTheme.lightSecondaryText,
                      ),
                    ),
                    SizedBox(height: 16.h),
                  ],
                  // web RejectedOnboarding: "Edit Existing" keeps the previous
                  // details and documents; "Create New" starts blank.
                  if (canEdit) ...[
                    AuthPrimaryButton(
                      label: 'Edit Existing Onboarding',
                      onPressed: () => reapply(editExisting: true),
                    ),
                    SizedBox(height: 12.h),
                    OutlinedButton(
                      onPressed: () => reapply(editExisting: false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(double.infinity, 48.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Create New Onboarding',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ] else
                    AuthPrimaryButton(
                      label: 'Re-apply now',
                      onPressed: () => reapply(editExisting: false),
                    ),
                  SizedBox(height: 12.h),
                ],
                TextButton(
                  onPressed: () async {
                    await ref.read(authControllerProvider.notifier).logout();
                    if (context.mounted) context.go('/phone-login');
                  },
                  child: Text(
                    'Back to login',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
