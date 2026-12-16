import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../profile/cms_page.dart';
import '../../profile/support_contact.dart';

/// The version of the installed app.
final _appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

/// The company numbers the admin publishes (marketing page → `statsHighlights:
/// [{ label, value }]`).
final _companyStatsProvider =
    FutureProvider<List<({String label, String value})>>((ref) async {
      final raw = (await ref.watch(
        marketingPageProvider.future,
      ))['statsHighlights'];
      return [
        if (raw is List)
          for (final e in raw)
            if (e is Map)
              if ((
                    label: (e['label'] ?? '').toString().trim(),
                    value: (e['value'] ?? '').toString().trim(),
                  )
                  case final s when s.label.isNotEmpty && s.value.isNotEmpty)
                s,
      ];
    });

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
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
          context.l10n.aboutUs,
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
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1.
              _buildHeroCard(isDark, textColor, secondaryTextColor),

              SizedBox(height: 14.h),

              // 2.
              _buildMetricsBar(ref, isDark, textColor, secondaryTextColor),

              SizedBox(height: 14.h),

              // 3.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildMissionCard(
                      isDark,
                      textColor,
                      secondaryTextColor,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _buildVisionCard(
                      isDark,
                      textColor,
                      secondaryTextColor,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 20.h),

              // 4.
              _buildSectionTitle(context.l10n.aboutWhyChooseFudron, isDark),
              SizedBox(height: 12.h),
              _buildWhyChooseUsCard(isDark, textColor, secondaryTextColor),

              SizedBox(height: 16.h),

              // 5.
              _buildCompanyInfoCard(
                context,
                isDark,
                textColor,
                secondaryTextColor,
              ),

              SizedBox(height: 16.h),

              // 6.
              _buildThankYouCard(isDark, textColor, secondaryTextColor),

              SizedBox(height: 20.h),

              // 7.
              Column(
                children: [
                  if (ref.watch(_appVersionProvider).value case final version?)
                    Text(
                      context.l10n.aboutVersion(version),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  SizedBox(height: 2.h),
                  Text(
                    context.l10n.privacyCopyright('${DateTime.now().year}'),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: secondaryTextColor,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          context.l10n.aboutTagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.favorite_rounded,
                        color: AppColors.primary,
                        size: 14.sp,
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: double.infinity,
                      minHeight: 48.h,
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Haptics.light();
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(0, 48.h),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: Text(
                        context.l10n.commonClose,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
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
              ? [AppColors.primaryTintDark, AppColors.primaryTintDarkStrong]
              : [AppColors.primaryTint, AppColors.primaryTintStrong],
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
          // Left Content Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand Logo & Category Subtitle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'fudron',
                          style: TextStyle(
                            fontSize: 28.sp,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Container(
                      padding: EdgeInsets.all(3.r),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.white,
                        size: 10.sp,
                      ),
                    ),
                  ],
                ),
                Text(
                  appL10n.aboutFoodAndDrink,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 3.h),
                Container(
                  width: 32.w,
                  height: 2.5.h,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),

                SizedBox(height: 12.h),

                // Headline
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                    children: [
                      TextSpan(
                        text: appL10n.aboutHeadlineLine1,
                        style: TextStyle(color: textColor),
                      ),
                      TextSpan(
                        text: appL10n.aboutHeadlineLine2,
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 8.h),

                // Description
                Text(
                  appL10n.aboutDescription,
                  style: TextStyle(
                    fontSize: 11.sp,
                    height: 1.35,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 12.w),

          // Right 3D Illustration Asset
          SizedBox(
            width: 135.w,
            height: 150.h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: Image.asset(
                'assets/images/about_hero.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.fastfood_rounded,
                    color: AppColors.primary,
                    size: 48.sp,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 2.
  Widget _buildMetricsBar(
    WidgetRef ref,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    final metrics = [
      for (final s in (ref.watch(_companyStatsProvider).value ?? const []).take(
        2,
      ))
        {'icon': Icons.groups_rounded, 'stat': s.value, 'label': s.label},
      {
        'icon': Icons.two_wheeler_rounded,
        'stat': appL10n.aboutStatFast,
        'label': appL10n.aboutStatDelivery,
      },
      {
        'icon': Icons.shield_outlined,
        'stat': appL10n.aboutStatSecure,
        'label': appL10n.aboutStatPayments,
      },
      {
        'icon': Icons.percent_rounded,
        'stat': appL10n.aboutStatBest,
        'label': appL10n.aboutStatOffers,
      },
    ];

    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(metrics.length, (index) {
          final m = metrics[index];
          final showDivider = index < metrics.length - 1;

          return Expanded(
            child: Container(
              decoration: showDivider
                  ? BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : const Color(0xFFF0F0F0),
                          width: 1,
                        ),
                      ),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(7.r),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      m['icon'] as IconData,
                      color: AppColors.primary,
                      size: 16.sp,
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    m['stat'] as String,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    m['label'] as String,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  /// 3.
  Widget _buildMissionCard(
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: EdgeInsets.all(14.r),
      constraints: BoxConstraints(minHeight: 165.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.primaryTintDark : AppColors.primaryTint,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark
              ? AppColors.primaryTintDarkStrong
              : AppColors.primaryTintStrong,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryTintDarkStrong
                      : AppColors.primaryTintStrong,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.track_changes_rounded,
                  color: AppColors.primary,
                  size: 18.sp,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appL10n.aboutOurMission,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Container(
                      width: 20.w,
                      height: 2.h,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            appL10n.aboutMissionText,
            style: TextStyle(
              fontSize: 11.sp,
              height: 1.35,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 3.
  Widget _buildVisionCard(
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: EdgeInsets.all(14.r),
      constraints: BoxConstraints(minHeight: 165.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? const Color(0xFF1C422C) : const Color(0xFFDCFCE7),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1B3B29)
                      : const Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.visibility_outlined,
                  color: const Color(0xFF16A34A),
                  size: 18.sp,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appL10n.aboutOurVision,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Container(
                      width: 20.w,
                      height: 2.h,
                      color: const Color(0xFF16A34A),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            appL10n.aboutVisionText,
            style: TextStyle(
              fontSize: 11.sp,
              height: 1.35,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 4.
  Widget _buildSectionTitle(String title, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 24.w,
          height: 2.h,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(1.r),
          ),
        ),
        SizedBox(width: 10.w),
        Flexible(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w800,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
        ),
        SizedBox(width: 10.w),
        Container(
          width: 24.w,
          height: 2.h,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(1.r),
          ),
        ),
      ],
    );
  }

  /// 4.
  Widget _buildWhyChooseUsCard(
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    final features = [
      {
        'icon': Icons.lunch_dining_rounded,
        'title': appL10n.aboutFeatureVarietyTitle,
        'desc': appL10n.aboutFeatureVarietyDesc,
      },
      {
        'icon': Icons.electric_bolt_rounded,
        'title': appL10n.aboutFeatureFastTitle,
        'desc': appL10n.aboutFeatureFastDesc,
      },
      {
        'icon': Icons.location_on_rounded,
        'title': appL10n.aboutFeatureTrackingTitle,
        'desc': appL10n.aboutFeatureTrackingDesc,
      },
      {
        'icon': Icons.credit_card_rounded,
        'title': appL10n.aboutFeaturePaymentsTitle,
        'desc': appL10n.aboutFeaturePaymentsDesc,
      },
      {
        'icon': Icons.card_giftcard_rounded,
        'title': appL10n.aboutFeatureOffersTitle,
        'desc': appL10n.aboutFeatureOffersDesc,
      },
      {
        'icon': Icons.thumb_up_alt_rounded,
        'title': appL10n.aboutFeatureEasyTitle,
        'desc': appL10n.aboutFeatureEasyDesc,
      },
    ];

    return Container(
      padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 6.w),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / 6;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(features.length, (index) {
              final f = features[index];
              final showDivider = index < features.length - 1;

              return SizedBox(
                width: itemWidth,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w),
                  decoration: showDivider
                      ? BoxDecoration(
                          border: Border(
                            right: BorderSide(
                              color: isDark
                                  ? AppColors.borderDark
                                  : const Color(0xFFF0F0F0),
                              width: 1,
                            ),
                          ),
                        )
                      : null,
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(7.r),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          f['icon'] as IconData,
                          color: AppColors.primary,
                          size: 15.sp,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        f['title'] as String,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        f['desc'] as String,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9.sp,
                          height: 1.2,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  /// 5.
  Widget _buildCompanyInfoCard(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    final items = [
      {
        'icon': Icons.label_outlined,
        'title': context.l10n.aboutCompanyName,
        'value': 'Fudron',
        'isLink': false,
      },
      {
        'icon': Icons.grid_view_rounded,
        'title': context.l10n.aboutCategory,
        'value': context.l10n.aboutFoodAndDrink,
        'isLink': false,
      },
      {
        'icon': Icons.language_rounded,
        'title': context.l10n.aboutWebsite,
        'value': 'fudron.com',
        'isLink': true,
        'url': 'https://fudron.com',
      },
      // The same contact as Help & Support, not a placeholder of its own.
      if (SupportContact.hasEmail)
        {
          'icon': Icons.email_outlined,
          'title': context.l10n.aboutEmail,
          'value': SupportContact.email,
          'isLink': false,
          'url': 'mailto:${SupportContact.email}',
        },
      if (SupportContact.hasPhone)
        {
          'icon': Icons.phone_outlined,
          'title': context.l10n.aboutCustomerSupport,
          'value': '${SupportContact.countryCode} ${SupportContact.phone}'
              .trim(),
          'isLink': false,
          'url': 'tel:${SupportContact.countryCode}${SupportContact.phone}',
        },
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
            onTap: item['url'] != null
                ? () => _launchUrl(item['url'] as String)
                : null,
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
                      Icon(
                        item['icon'] as IconData,
                        color: AppColors.primary,
                        size: 18.sp,
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        item['title'] as String,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          item['value'] as String,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: item['isLink'] == true
                                ? AppColors.primary
                                : secondaryTextColor,
                          ),
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: isDark
                            ? AppColors.borderDark
                            : const Color(0xFFCCCCCC),
                        size: 16.sp,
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

  /// 6.
  Widget _buildThankYouCard(
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isDark
              ? [AppColors.primaryTintDark, AppColors.primaryTintDarkStrong]
              : [AppColors.primaryTint, AppColors.primaryTintStrong],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark
              ? AppColors.primaryTintDarkStrong
              : AppColors.primaryTintStrong,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_rounded,
              color: const Color(0xFFFF3B30),
              size: 18.sp,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appL10n.aboutThankYouTitle,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  appL10n.aboutThankYouSubtitle,
                  style: TextStyle(fontSize: 11.sp, color: secondaryTextColor),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          SizedBox(
            width: 80.w,
            height: 55.h,
            child: Image.asset(
              'assets/images/about_thank_you_food.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.local_dining_rounded,
                color: AppColors.primary,
                size: 32.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
