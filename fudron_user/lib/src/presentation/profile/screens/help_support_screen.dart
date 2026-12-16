import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../generated/l10n/app_localizations.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../navigation/route_names.dart';
import '../cms_page.dart';
import '../support_contact.dart';

/// Live chat needs /food/chat/*, which the live backend does not have.
const bool _liveChatSupported = false;

class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key});

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    Haptics.light();
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (context.mounted) {
          AppSnackbar.error(context, context.l10n.helpDialerError(phoneNumber));
        }
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.info(context, context.l10n.supportCalling(phoneNumber));
      }
    }
  }

  Future<void> _sendEmail(BuildContext context, String emailAddress) async {
    Haptics.light();
    final Uri launchUri = Uri(
      scheme: 'mailto',
      path: emailAddress,
      queryParameters: {'subject': 'Support Request - Fudron App'},
    );
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (context.mounted) {
          AppSnackbar.error(
            context,
            context.l10n.helpEmailClientError(emailAddress),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.info(
          context,
          context.l10n.supportOpeningMail(emailAddress),
        );
      }
    }
  }

  void _showInfoModal(BuildContext context, String title, String content) {
    Haptics.light();
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textColor = isDark
            ? AppColors.textPrimaryDark
            : AppColors.textPrimaryLight;
        final secondaryTextColor = isDark
            ? AppColors.textSecondaryDark
            : AppColors.textSecondaryLight;

        return Container(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          // isScrollControlled lets this grow to full height; long text at
          // large font then scrolls instead of overflowing.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFDDDDDD),
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    height: 1.4,
                    color: secondaryTextColor,
                  ),
                ),
                SizedBox(height: 24.h),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 44.h,
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(0, 44.h),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.helpGotIt,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    SupportContact.watch(ref);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : const Color(0xFFF9FAFB);
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardBg,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.chevron_left_rounded, size: 28.sp, color: textColor),
          onPressed: () {
            Haptics.light();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          context.l10n.helpAndSupport,
          style: TextStyle(
            color: textColor,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1.
              _buildHeroCard(
                context.l10n,
                isDark,
                textColor,
                secondaryTextColor,
              ),

              SizedBox(height: 20.h),

              // 2.
              _buildSectionTitle(context.l10n.helpQuickHelp, textColor),
              SizedBox(height: 10.h),
              _buildQuickHelpCard(
                context,
                ref,
                isDark,
                textColor,
                secondaryTextColor,
              ),

              SizedBox(height: 20.h),

              // 3.
              if (!SupportContact.isEmpty || _liveChatSupported) ...[
                _buildSectionTitle(context.l10n.helpContactUs, textColor),
                SizedBox(height: 10.h),
                _buildContactUsCard(
                  context,
                  isDark,
                  textColor,
                  secondaryTextColor,
                ),
              ],

              SizedBox(height: 24.h),

              // 4.
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: AppColors.primary,
                      size: 16.sp,
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      context.l10n.supportThankYou,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.helpAlwaysHere,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  /// 1.
  Widget _buildHeroCard(
    AppLocalizations l10n,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [AppColors.primaryTintDark, AppColors.primaryTintDark]
              : [AppColors.primaryTint, AppColors.primaryTint],
        ),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isDark
              ? AppColors.primaryTintDarkStrong
              : AppColors.primaryTintStrong,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.helpHeroLine1,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  l10n.helpHeroLine2,
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  l10n.helpHeroSubtitle,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: secondaryTextColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          SizedBox(
            width: 125.w,
            height: 115.h,
            child: Image.asset(
              'assets/images/help_support_headphones.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.headset_mic_rounded,
                color: AppColors.primary,
                size: 64.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15.sp,
        fontWeight: FontWeight.w800,
        color: textColor,
      ),
    );
  }

  /// 2.
  Widget _buildQuickHelpCard(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    final faqs = ref.watch(faqsProvider).value ?? const <CmsFaq>[];
    final items = [
      if (faqs.isNotEmpty)
        (
          icon: Icons.description_outlined,
          title: context.l10n.helpFaqsTitle,
          subtitle: context.l10n.helpFaqsSubtitle,
          onTap: () => _showInfoModal(
            context,
            context.l10n.helpFaqsTitle,
            faqs.map((f) => '${f.question}\n${f.answer}').join('\n\n'),
          ),
        ),
      (
        icon: Icons.assignment_outlined,
        title: context.l10n.helpOrderIssuesTitle,
        subtitle: context.l10n.helpOrderIssuesSubtitle,
        onTap: () {
          Haptics.light();
          context.push(RouteNames.orders);
        },
      ),
      (
        icon: Icons.replay_rounded,
        title: context.l10n.helpRefundTitle,
        subtitle: context.l10n.helpRefundSubtitle,
        onTap: () {
          Haptics.light();
          context.push(RouteNames.wallet);
        },
      ),
      if (SupportContact.hasEmail)
        (
          icon: Icons.shield_outlined,
          title: context.l10n.helpReportTitle,
          subtitle: context.l10n.helpReportSubtitle,
          onTap: () => _sendEmail(context, SupportContact.email),
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.borderDark : const Color(0xFFEEEEEE),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;

          return InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? Radius.circular(16.r) : Radius.zero,
              bottom: isLast ? Radius.circular(16.r) : Radius.zero,
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.icon,
                          color: AppColors.primary,
                          size: 18.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              item.subtitle,
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: isDark
                            ? AppColors.borderDark
                            : const Color(0xFFCCCCCC),
                        size: 18.sp,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Divider(
                    height: 1,
                    indent: 14.w,
                    endIndent: 14.w,
                    color: isDark
                        ? AppColors.borderDark
                        : const Color(0xFFF2F2F2),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// 3.
  Widget _buildContactUsCard(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.borderDark : const Color(0xFFEEEEEE),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 1.
          if (SupportContact.hasPhone)
            InkWell(
              onTap: () => _makePhoneCall(context, SupportContact.phone),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.phone_in_talk_rounded,
                        color: const Color(0xFF16A34A),
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.helpCallUs,
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.helpCallUsSubtitle,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          SupportContact.phone,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFCCCCCC),
                      size: 18.sp,
                    ),
                  ],
                ),
              ),
            ),
          if (SupportContact.hasPhone && SupportContact.hasEmail)
            Divider(
              height: 1,
              indent: 14.w,
              endIndent: 14.w,
              color: isDark ? AppColors.borderDark : const Color(0xFFF2F2F2),
            ),

          // 2.
          if (SupportContact.hasEmail)
            InkWell(
              onTap: () => _sendEmail(context, SupportContact.email),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE0F2FE),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mail_outline_rounded,
                        color: const Color(0xFF0284C7),
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.helpEmailUs,
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.helpEmailUsSubtitle,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          SupportContact.email,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFCCCCCC),
                      size: 18.sp,
                    ),
                  ],
                ),
              ),
            ),
          // 3.
          if (_liveChatSupported) ...[
            Divider(
              height: 1,
              indent: 14.w,
              endIndent: 14.w,
              color: isDark ? AppColors.borderDark : const Color(0xFFF2F2F2),
            ),
            InkWell(
              onTap: () {
                Haptics.light();
                context.push(RouteNames.chat);
              },
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(16.r),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3E8FF),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: const Color(0xFF9333EA),
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.helpLiveChat,
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.helpLiveChatSubtitle,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.primaryTintStrong,
                            width: 1,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.l10n.helpLiveChatHours,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFCCCCCC),
                      size: 18.sp,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
