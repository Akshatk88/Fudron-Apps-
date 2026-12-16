import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../data/models/wallet_model.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../branding/app_colors.dart';
import '../viewmodels/referral_viewmodel.dart';
import 'ticket_clipper.dart';
import '../../../core/utils/localizations.dart';

class ReferralTicketCard extends ConsumerWidget {
  final double? width;
  final double? height;

  static const double aspectRatio = 417 / 520;

  const ReferralTicketCard({super.key, this.width, this.height});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details =
        ref.watch(referralDetailsProvider).value ?? const ReferralDetails();
    final user = ref.watch(authViewModelProvider).value;

    final code = details.referralCode.isNotEmpty
        ? details.referralCode
        : (user?.referralCode.isNotEmpty == true
              ? user!.referralCode
              : (user?.id ?? ''));
    final rewards = ref.watch(referralRewardsProvider).value;
    final reward = details.rewardAmount > 0
        ? details.rewardAmount
        : rewards?.referrer ?? 0;
    final friendReward = rewards?.referee ?? 0;

    final cardWidth = width ?? 260.w;
    final cardHeight = height ?? (cardWidth / aspectRatio);
    final notch = 14.r;

    return Container(
      width: cardWidth,
      height: cardHeight,
      decoration: BoxDecoration(
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipPath(
        clipper: TicketCardClipper(notch: notch),
        child: Container(
          width: cardWidth,
          height: cardHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(6.r),
                        decoration: const BoxDecoration(
                          color: Colors.white24,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.fastfood_rounded,
                          color: Colors.white,
                          size: 18.sp,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'FUDRON',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      context.l10n.referralTicketLabel,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              // 2.
              Row(
                children: List.generate(
                  24,
                  (index) => Expanded(
                    child: Container(
                      height: 1.5.h,
                      color: index % 2 == 0
                          ? Colors.white60
                          : Colors.transparent,
                    ),
                  ),
                ),
              ),

              // 3.
              Column(
                children: [
                  if (reward > 0)
                    Text(
                      friendReward == reward
                          ? context.l10n.referralYouAndFriendGet
                          : context.l10n.referralYouGet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  SizedBox(height: 2.h),
                  Text(
                    reward > 0
                        ? '₹${reward.toStringAsFixed(0)}'
                        : context.l10n.referralTitle,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: reward > 0 ? 34.sp : 22.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    friendReward > 0 && friendReward != reward
                        ? context.l10n.referralFriendGets(
                            '₹${friendReward.toStringAsFixed(0)}',
                          )
                        : context.l10n.referralOnFirstOrder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),

              // 4.
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 10.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  children: [
                    Text(
                      context.l10n.referralCodeLabel,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        code,
                        maxLines: 1,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
