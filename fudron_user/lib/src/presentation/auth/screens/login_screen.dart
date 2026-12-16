import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/utils/validators.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/haptics.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../widgets/login_hero_image.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/hero_curve_clipper.dart';
import 'otp_screen.dart';
import '../../../../generated/l10n/app_localizations.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? fromPath;
  final int initialTabIndex;

  const LoginScreen({super.key, this.fromPath, this.initialTabIndex = 0});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();

  final _phoneFocus = FocusNode();

  bool _isLoading = false;

  late AnimationController _btnScaleController;
  late Animation<double> _btnScaleAnimation;

  @override
  void initState() {
    super.initState();
    _btnScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _btnScaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _btnScaleController, curve: Curves.easeInOut),
    );

    _phoneFocus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneController.dispose();

    _phoneFocus.dispose();

    _btnScaleController.dispose();
    super.dispose();
  }

  String _getRedirectTarget() {
    final queryFrom = GoRouterState.of(context).uri.queryParameters['from'];
    return widget.fromPath ?? queryFrom ?? RouteNames.home;
  }

  void _handleContinue() async {
    Haptics.light();
    _btnScaleController.forward().then((_) => _btnScaleController.reverse());

    final phone = Validators.digitsOf(_phoneController.text);

    final phoneError = Validators.phone(phone);
    if (phoneError != null) {
      _showErrorSnackBar(phoneError);
      return;
    }

    setState(() => _isLoading = true);

    if (kDebugMode) {
      debugPrint('[AUTH] Phone entered: +91 $phone · requesting OTP');
    }
    final result = await ref
        .read(authViewModelProvider.notifier)
        .requestOtp(phone);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.ok) {
      _showErrorSnackBar(
        ref.read(authViewModelProvider.notifier).lastError ??
            AppLocalizations.of(context)!.authCouldNotSendOtp,
      );
      return;
    }

    Haptics.medium();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => OtpScreen(
          phoneNumber: phone,
          devOtp: result.devOtp,
          fromPath: _getRedirectTarget(),
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    AppSnackbar.error(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF757575);
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFFAF9F6);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
              // 1.
              _buildCurvedHeroHeader(context),

              // 2.
              SizedBox(
                height: 24,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 48,
                  maxHeight: 48,
                  child: Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryAlpha(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // 3.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    Text(
                      l10n.loginTitleExisting,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.loginSubtitleExisting,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: secondaryTextColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 4.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: _buildPhoneInputBox(
                  textColor,
                  secondaryTextColor,
                  isDark,
                ),
              ),

              const SizedBox(height: 28),

              // 5.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ScaleTransition(
                  scale: _btnScaleAnimation,
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 52),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDeep],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryAlpha(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      onPressed: _isLoading ? null : _handleContinue,
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    l10n.continueLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 6.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryTextColor,
                      height: 1.5,
                    ),
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: Icon(
                            Icons.shield_outlined,
                            color: AppColors.primary,
                            size: 15,
                          ),
                        ),
                      ),
                      TextSpan(text: l10n.agreeToTermsPrefix.trim()),
                      const TextSpan(text: '\n'),
                      TextSpan(
                        text: l10n.termsOfService,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            context.push(RouteNames.termsConditions);
                          },
                      ),
                      const TextSpan(text: '  &  '),
                      TextSpan(
                        text: l10n.privacyPolicy,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            context.push(RouteNames.privacyPolicy);
                          },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // 9.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _buildTrustFeature(
                        icon: Icons.check_circle_rounded,
                        iconColor: const Color(0xFF2E7D32),
                        bgColor: const Color(0xFFE8F5E9),
                        title: l10n.authTrustSecureTitle,
                        subtitle: l10n.authTrustSecureSubtitle,
                        textColor: textColor,
                        secondaryColor: secondaryTextColor,
                      ),
                    ),
                    Expanded(
                      child: _buildTrustFeature(
                        icon: Icons.flash_on_rounded,
                        iconColor: AppColors.primaryDeep,
                        bgColor: AppColors.primaryTint,
                        title: l10n.authTrustQuickTitle,
                        subtitle: l10n.authTrustQuickSubtitle,
                        textColor: textColor,
                        secondaryColor: secondaryTextColor,
                      ),
                    ),
                    Expanded(
                      child: _buildTrustFeature(
                        icon: Icons.favorite_rounded,
                        iconColor: const Color(0xFFE91E63),
                        bgColor: const Color(0xFFFCE4EC),
                        title: l10n.authTrustLovedTitle,
                        subtitle: l10n.authTrustLovedSubtitle,
                        textColor: textColor,
                        secondaryColor: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  /// Top Full-bleed Hero Image Header with Wave Arc Clipper
  Widget _buildCurvedHeroHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: 260,
      width: double.infinity,
      child: Stack(
        children: [
          ClipPath(
            clipper: HeroCurveClipper(),
            child: const SizedBox(
              height: 260,
              width: double.infinity,
              child: LoginHeroImage(),
            ),
          ),
          if (Navigator.of(context).canPop())
            Positioned(
              top: topPadding + 8,
              left: 16,
              child: Material(
                color: Colors.black.withValues(alpha: 0.35),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () {
                    Haptics.light();
                    context.pop();
                  },
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  BoxDecoration _fieldDecoration({
    required bool isFocused,
    required bool isDark,
  }) {
    return BoxDecoration(
      color: isDark ? AppColors.cardDark : Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: isFocused
            ? AppColors.primary
            : (isDark ? AppColors.borderDark : const Color(0xFFE5E7EB)),
        width: isFocused ? 1.6 : 1.2,
      ),
      boxShadow: isFocused
          ? [
              BoxShadow(
                color: AppColors.primaryAlpha(0.12),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ]
          : const [],
    );
  }

  /// Phone Input Box with Flag Prefix
  Widget _buildPhoneInputBox(
    Color textColor,
    Color secondaryColor,
    bool isDark,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      clipBehavior: Clip.antiAlias,
      decoration: _fieldDecoration(
        isFocused: _phoneFocus.hasFocus,
        isDark: isDark,
      ),
      child: Row(
        children: [
          // Flag + +91 Prefix
          Padding(
            padding: const EdgeInsets.only(left: 18.0, right: 12.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🇮🇳', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  '+91',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                  ),
                ),
              ],
            ),
          ),

          // Vertical Divider line
          Container(
            width: 1,
            height: 28,
            color: isDark ? AppColors.borderDark : const Color(0xFFE2E8F0),
          ),

          const SizedBox(width: 14),

          // Input TextField
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 18.0),
              child: TextField(
                controller: _phoneController,
                focusNode: _phoneFocus,
                readOnly: false,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleContinue(),
                cursorColor: AppColors.primary,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  filled: false,
                  fillColor: Colors.transparent,
                  hintText: AppLocalizations.of(context)!.authEnterMobileHint,
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : const Color(0xFF94A3B8),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w400,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Trust Feature Column (Icon circle + Title + Subtitle)
  Widget _buildTrustFeature({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required Color textColor,
    required Color secondaryColor,
  }) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDeep,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: secondaryColor, height: 1.2),
        ),
      ],
    );
  }
}
