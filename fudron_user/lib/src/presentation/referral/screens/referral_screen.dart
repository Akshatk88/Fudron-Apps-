import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/back_navigation.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/referral_audio_player.dart';
import '../../../data/models/wallet_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../viewmodels/referral_viewmodel.dart';
import '../widgets/refer_earn_background.dart';
import '../widgets/referral_ticket_card.dart';
import '../../../core/utils/localizations.dart';

class ReferralScreen extends ConsumerStatefulWidget {
  const ReferralScreen({super.key});

  @override
  ConsumerState<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends ConsumerState<ReferralScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _printAnimation;
  late Animation<double> _scaleAnimation;

  bool _isPrintingStarted = false;
  bool _isButtonPressed = false;

  double get _ticketWidth => 260.r;
  double get _ticketHeight => _ticketWidth / ReferralTicketCard.aspectRatio;

  // Ticket feeds out for a steady 4s (like an ATM receipt), then a quick 500ms
  // settle/bounce once it's fully out.
  static const int _printMs = 4000;
  static const int _settleMs = 500;
  static const int _totalMs = _printMs + _settleMs;
  static const double _printEndFraction = _printMs / _totalMs;

  @override
  void initState() {
    super.initState();
    ReferralAudioPlayer().init();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );

    // 1.
    _printAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, _printEndFraction, curve: Curves.linear),
      ),
    );

    // 2.
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(_printEndFraction, 1.0, curve: Curves.easeInOut),
      ),
    );

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        // Give the user a beat to see the finished ticket before moving to the
        // dedicated result page.
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) context.push('/refer-earn/ticket');
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    ReferralAudioPlayer().stop();
    super.dispose();
  }

  void _startPrinting(ReferralDetails details) {
    Haptics.medium();
    ReferralAudioPlayer().playOnce();
    setState(() => _isPrintingStarted = true);
    _animationController.forward();
  }

  Widget _buildStatusChip(ReferralInvite partner) {
    Color color;
    Color bg;
    String text;

    final statusLower = partner.status.toLowerCase();
    if (statusLower == 'credited') {
      color = AppColors.successDeep;
      bg = AppColors.successSoft;
      text = partner.earnedAmount > 0
          ? context.l10n.referralEarnedAmount(
              '₹${partner.earnedAmount.toStringAsFixed(0)}',
            )
          : context.l10n.referralStatusCredited;
    } else if (statusLower == 'rejected') {
      color = AppColors.errorDeep;
      bg = AppColors.errorSoft;
      text = partner.reason?.isNotEmpty == true
          ? partner.reason!
          : context.l10n.referralStatusRejected;
    } else {
      color = AppColors.pending;
      bg = AppColors.pendingSoft;
      text = context.l10n.referralStatusWaiting;
    }

    return Container(
      constraints: BoxConstraints(maxWidth: 140.w),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 10.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(referralDetailsProvider);

    return Scaffold(
      backgroundColor: ReferEarnBackground.solid,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.backOr(),
        ),
        title: Text(
          context.l10n.referralTitle,
          style: TextStyle(color: Colors.white, fontSize: 16.sp),
        ),
        centerTitle: true,
      ),
      body: ReferEarnBackground(
        child: detailsAsync.when(
          data: (details) {
            final reward = details.rewardAmount > 0
                ? details.rewardAmount
                : ref.watch(referralRewardsProvider).value?.referrer ?? 0;
            final rewardStr = reward > 0
                ? '₹${reward.toStringAsFixed(0)}'
                : null;
            final totalEarnedStr = details.totalEarnings.toStringAsFixed(0);
            final totalInvited = details.totalInvited > 0
                ? details.totalInvited
                : details.referralCount;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  SizedBox(height: 20.h),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_alt_outlined,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Text(
                      rewardStr == null
                          ? context.l10n.referralInviteHeadlineNoAmount
                          : context.l10n.referralInviteHeadline(rewardStr),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Text(
                      rewardStr == null
                          ? context.l10n.referralEarnCreditsSubtitle
                          : context.l10n.referralEarnWhenFriendOrders(
                              rewardStr,
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // A Wrap so the two stats stack on a narrow phone at large
                  // text instead of overflowing.
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16.w,
                    children: [
                      Text(
                        context.l10n.referralTotalEarned('₹$totalEarnedStr'),
                        style: TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.l10n.referralCount(totalInvited),
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 30.h),

                  // Main printer animation area
                  SizedBox(
                    height: 400.h,
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _scaleAnimation.value,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.topCenter,
                              children: [
                                // 1.
                                Container(
                                  width: 320.w,
                                  height: 380.h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(24.r),
                                  ),
                                  child: Column(
                                    children: [
                                      SizedBox(height: 20.h),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 20.w,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              width: 12.r,
                                              height: 12.r,
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            SizedBox(width: 8.w),
                                            Flexible(
                                              child: Text(
                                                context
                                                    .l10n
                                                    .referralPrinterLabel,
                                                textAlign: TextAlign.right,
                                                style: TextStyle(
                                                  color: Colors.grey,
                                                  fontWeight: FontWeight.bold,
                                                  height: 1.1,
                                                  fontSize: 12.sp,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: 40.h),

                                      // The slot the ticket prints out of
                                      Container(
                                        height: 15.h,
                                        width: 280.w,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade300,
                                          borderRadius: BorderRadius.circular(
                                            10.r,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black26,
                                              blurRadius: 5,
                                              offset: Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: Container(
                                            height: 4.h,
                                            width: 270.w,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // 2.
                                Positioned(
                                  top: 110.h,
                                  child: ClipRect(
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      heightFactor: _printAnimation.value,
                                      child: ImageFiltered(
                                        imageFilter: ImageFilter.blur(
                                          sigmaX:
                                              (1 - _printAnimation.value) * 10,
                                          sigmaY:
                                              (1 - _printAnimation.value) * 10,
                                        ),
                                        child: ReferralTicketCard(
                                          width: _ticketWidth,
                                          height: _ticketHeight,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // 3.
                                if (!_isPrintingStarted)
                                  Positioned(
                                    top: 200.h,
                                    child: GestureDetector(
                                      onTapDown: (_) => setState(
                                        () => _isButtonPressed = true,
                                      ),
                                      onTapCancel: () => setState(
                                        () => _isButtonPressed = false,
                                      ),
                                      onTapUp: (_) {
                                        setState(
                                          () => _isButtonPressed = false,
                                        );
                                        _startPrinting(details);
                                      },
                                      child: AnimatedScale(
                                        scale: _isButtonPressed ? 0.88 : 1.0,
                                        duration: const Duration(
                                          milliseconds: 120,
                                        ),
                                        curve: Curves.easeOut,
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 120.r,
                                              height: 120.r,
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white24,
                                                  width: 10.w,
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.touch_app,
                                                color: Colors.white,
                                                size: 50.sp,
                                              ),
                                            ),
                                            SizedBox(height: 20.h),
                                            Text(
                                              context.l10n.referralTapToCreate,
                                              style: TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 1.2,
                                                fontSize: 13.sp,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Invited Friends List
                  if (details.invitedFriends.isNotEmpty) ...[
                    SizedBox(height: 40.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              context.l10n.referralInvitedFriends,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: details.invitedFriends.length,
                      itemBuilder: (context, index) {
                        final partner = details.invitedFriends[index];
                        return Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 6.h,
                          ),
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Expanded so a long name ellipsizes instead of
                              // pushing the status chip off the card.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      partner.name.isNotEmpty
                                          ? partner.name
                                          : partner.phone,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      partner.phone.isNotEmpty
                                          ? partner.phone
                                          : context.l10n.referralFriendFallback,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              _buildStatusChip(partner),
                            ],
                          ),
                        );
                      },
                    ),
                  ],

                  // Plus the system nav bar, so the last row scrolls clear of
                  // it.
                  SizedBox(
                    height: 40.h + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                ],
              ),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonBanner(height: 380),
          ),
          error: (e, _) => Center(
            child: Text(
              context.l10n.referralError('$e'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      ),
    );
  }
}
