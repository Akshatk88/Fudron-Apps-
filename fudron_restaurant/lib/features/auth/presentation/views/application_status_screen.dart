import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_controller.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';

/// Shown after registration and after an OTP login whose restaurant is still
/// `pending`, matching the web's VerificationPending page.
class ApplicationStatusScreen extends ConsumerWidget {
  const ApplicationStatusScreen({
    super.key,
    required this.status,
    required this.message,
    this.phone = '',
  });

  final String status;
  final String message;
  final String phone;

  bool get _isRejected => status == 'rejected';

  String get _displayPhone {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return phone;
    return '+91 ${digits.substring(digits.length - 10)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // verify-otp hands a rejected number a registration token for re-apply.
    final auth = ref.watch(authControllerProvider);
    final rejectedAuth = _isRejected && auth is AuthRejected ? auth : null;
    final canReapply = rejectedAuth?.canReapply == true;
    final reapplyPhone = rejectedAuth != null && rejectedAuth.phone.isNotEmpty
        ? rejectedAuth.phone
        : phone;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F2),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ResponsiveCenter(
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: _isRejected
                          ? StatusColors.failedBg
                          : StatusColors.pendingBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isRejected
                          ? Icons.cancel_outlined
                          : Icons.hourglass_top_rounded,
                      color: _isRejected
                          ? StatusColors.failed
                          : StatusColors.pending,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _isRejected
                        ? 'APPLICATION REJECTED'
                        : 'VERIFICATION PENDING',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: _isRejected
                          ? StatusColors.failed
                          : StatusColors.pending,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isRejected
                        ? 'Your application was not approved'
                        : 'Your restaurant is under review',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isRejected
                        ? message
                        : 'Fudron received your onboarding details successfully. Our team will '
                              'verify your restaurant and activate your dashboard once approval '
                              'is complete.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF4F1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRejected ? 'Need help?' : 'What happens next',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          !_isRejected
                              ? 'We will notify you once the verification is approved.'
                              : canReapply
                              ? '"Edit & Re-apply" keeps your previous details so '
                                    'you can fix them. "Start Fresh" clears them and '
                                    'you fill the form from scratch.'
                              : 'Log in with your registered number to re-apply, '
                                    'or contact Fudron partner support to know more.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                        if (phone.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Registered phone: $_displayPhone',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (canReapply) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => context.go(
                          '/register',
                          extra: {'phone': reapplyPhone, 'reapply': 'edit'},
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Edit & Re-apply',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => context.go(
                          '/register',
                          extra: {'phone': reapplyPhone, 'reapply': 'fresh'},
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Start Fresh',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () async {
                        await ref
                            .read(authControllerProvider.notifier)
                            .logout();
                        if (context.mounted) context.go('/login');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        side: const BorderSide(color: Colors.black12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Back to login',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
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
