import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../../../di/push_providers.dart';
import '../widgets/hero_curve_clipper.dart';
import 'profile_setup_screen.dart';
import '../widgets/login_hero_image.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;

  /// Echoed back by the backend on dev/staging builds so the field can be
  /// prefilled.
  final String? devOtp;

  /// Name and optional email the user already typed on the sign-up screen.
  final String? name;
  final String? email;
  final String? fromPath;

  const OtpScreen({
    super.key,
    required this.phoneNumber,
    this.devOtp,
    this.name,
    this.email,
    this.fromPath,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  int _resendCountdown = 30;
  Timer? _timer;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      debugPrint('[AUTH] OTP screen opened for +91 ${widget.phoneNumber}');
    }
    _startResendTimer();

    // The boxes start empty — the user types the code they received.
    if (kDebugMode && widget.devOtp != null) {
      debugPrint('[AUTH] dev OTP echoed by server: ${widget.devOtp}');
    }

    // Each box repaints its highlight and selects its digit when it gains
    // focus.
    for (var i = 0; i < 4; i++) {
      final box = i;
      _focusNodes[box].addListener(() => _onBoxFocusChanged(box));
    }

    // Auto focus first field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNodes[0].requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _resendCountdown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        if (mounted) setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  String get _enteredOtp => _controllers.map((c) => c.text).join();

  /// Called whenever a box gains or loses focus.
  void _onBoxFocusChanged(int index) {
    if (!mounted) return;
    if (_focusNodes[index].hasFocus) {
      final c = _controllers[index];
      c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
    }
    setState(() {});
  }

  void _selectBox(int index) {
    final c = _controllers[index];
    c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
  }

  /// Backspace pressed in an already-empty box: step back and clear the
  /// previous digit, the way a PIN field is expected to behave.
  KeyEventResult _onBoxKey(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onOtpDigitChanged(int index, String value) {
    // More than one digit at once = a pasted or auto-filled code.
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      final start = digits.length >= 4 ? 0 : index;
      for (var i = 0; i < digits.length && start + i < 4; i++) {
        _controllers[start + i].text = digits[i];
      }
      Haptics.light();
      final next = (start + digits.length).clamp(0, 3);
      if (_enteredOtp.length == 4) {
        _focusNodes[next].unfocus();
        if (!_isVerifying) _verifyOtp();
      } else {
        _focusNodes[next].requestFocus();
      }
      return;
    }

    if (value.isNotEmpty) {
      Haptics.light();
      if (index < 3) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        if (_enteredOtp.length == 4 && !_isVerifying) {
          _verifyOtp();
        }
      }
    } else {
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
  }

  void _verifyOtp() async {
    // Re-entry guard: the button and the auto-submit path must never both fire.
    if (_isVerifying) return;

    final enteredOtp = _enteredOtp;
    if (enteredOtp.length < 4) {
      _showSnackBar(AppSnackbarType.warning, context.l10n.authEnter4DigitCode);
      return;
    }

    setState(() => _isVerifying = true);
    Haptics.medium();

    if (kDebugMode) debugPrint('[AUTH] OTP entered: $enteredOtp');

    final notifier = ref.read(authViewModelProvider.notifier);
    // Submit exactly what the user typed.
    String? pushToken;
    try {
      pushToken = await ref
          .read(pushServiceProvider)
          .currentToken()
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      pushToken = null;
    }
    if (!mounted) return;
    final session = await notifier.verifyOtp(
      phone: widget.phoneNumber,
      otp: enteredOtp,
      name: widget.name,
      fcmToken: pushToken,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (session == null) {
      // Failure path: no session was created, no auth state changed, no
      // navigation — the user stays a guest.
      _showSnackBar(
        AppSnackbarType.error,
        notifier.lastError ?? context.l10n.authInvalidOtp,
      );
      Haptics.error();
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
      return;
    }

    Haptics.success();
    if (kDebugMode) debugPrint('[AUTH] Login completed · redirecting');

    final target = widget.fromPath ?? RouteNames.home;

    // A brand-new account has no usable name yet — finish onboarding before
    // dropping the user into the app.
    if (session.needsProfileSetup) {
      final typedName = widget.name?.trim() ?? '';
      final typedEmail = widget.email?.trim() ?? '';

      // The server flags every new account as "needs setup", even when the user
      // already gave their name on the sign-up screen.
      var profileDone = session.user.isProfileComplete;
      if (!profileDone && typedName.isNotEmpty) {
        setState(() => _isVerifying = true);
        profileDone = await notifier.updateProfile(
          name: typedName,
          email: typedEmail.isEmpty ? null : typedEmail,
        );
        if (!mounted) return;
        setState(() => _isVerifying = false);
      }

      if (!profileDone) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ProfileSetupScreen(
              redirectTo: target,
              initialName: typedName,
              initialEmail: typedEmail,
            ),
          ),
        );
        return;
      }
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    context.go(target);
  }

  bool _isResending = false;

  void _handleResendOtp() async {
    // One request per tap: ignore taps while the countdown runs or a resend is
    // already on its way.
    if (_resendCountdown > 0 || _isResending) return;
    Haptics.light();

    for (final c in _controllers) {
      c.clear();
    }
    setState(() => _isResending = true);
    _startResendTimer();

    final result = await ref
        .read(authViewModelProvider.notifier)
        .requestOtp(widget.phoneNumber);
    if (!mounted) return;
    setState(() => _isResending = false);

    if (!result.ok) {
      // Failed: let them try again right away instead of waiting 30s.
      _timer?.cancel();
      setState(() => _resendCountdown = 0);
      _showSnackBar(
        AppSnackbarType.error,
        ref.read(authViewModelProvider.notifier).lastError ??
            context.l10n.authCouldNotResendOtp,
      );
      return;
    }
    if (_focusNodes.isNotEmpty) _focusNodes.first.requestFocus();
    _showSnackBar(
      AppSnackbarType.success,
      context.l10n.authNewOtpSent(widget.phoneNumber),
    );
  }

  void _showSnackBar(AppSnackbarType type, String msg) {
    if (!mounted) return;
    AppSnackbar.show(
      context,
      msg,
      type: type,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFFAF9F6);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
              // Top Curved Hero Image Banner
              SizedBox(
                height: 240,
                width: double.infinity,
                child: Stack(
                  children: [
                    ClipPath(
                      clipper: HeroCurveClipper(),
                      child: const SizedBox(
                        height: 240,
                        width: double.infinity,
                        child: LoginHeroImage(),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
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
              ),

              const SizedBox(height: 12),

              // Title & Subtitle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.authVerifyOtpTitle,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.authEnterCodeSentTo(widget.phoneNumber),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: secondaryColor,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 4 PIN Code Entry Cells
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(4, (index) {
                    final isFocused = _focusNodes[index].hasFocus;
                    return Container(
                      width: 58,
                      height: 60,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: isDark
                            ? (isFocused
                                  ? const Color(0xFF2E2E2E)
                                  : AppColors.cardDark)
                            : (isFocused
                                  ? Colors.white
                                  : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isFocused
                              ? AppColors.primary
                              : (isDark
                                    ? AppColors.borderDark
                                    : const Color(0xFFE0E0E0)),
                          width: isFocused ? 1.8 : 1.0,
                        ),
                        boxShadow: isFocused
                            ? [
                                BoxShadow(
                                  color: AppColors.primaryAlpha(0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Focus(
                          canRequestFocus: false,
                          skipTraversal: true,
                          onKeyEvent: (_, event) => _onBoxKey(index, event),
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            onTap: () => _selectBox(index),
                            cursorColor: AppColors.primary,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                            // Up to 4: a whole code can be pasted or
                            // auto-filled into one box and is spread out in
                            // _onOtpDigitChanged.
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: const InputDecoration(
                              counterText: '',
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (val) => _onOtpDigitChanged(index, val),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 32),

              // Verify Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 52,
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 4,
                      shadowColor: AppColors.primary.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    onPressed: _isVerifying ? null : _verifyOtp,
                    child: _isVerifying
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            context.l10n.authVerifyAndContinue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Resend OTP Countdown & Button — a Wrap so the button drops to
              // its own line on a narrow phone instead of overflowing.
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    context.l10n.authDidntReceiveOtp,
                    style: TextStyle(fontSize: 13.5, color: secondaryColor),
                  ),
                  if (_isResending)
                    Text(
                      context.l10n.authSending,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    )
                  else if (_resendCountdown > 0)
                    Text(
                      context.l10n.authResendIn(_resendCountdown),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    )
                  else
                    TextButton(
                      onPressed: _handleResendOtp,
                      child: Text(
                        context.l10n.authResendOtp,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
