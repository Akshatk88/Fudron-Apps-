import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuthException, PhoneAuthCredential;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/services/firebase_phone_auth.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_controller.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';
import 'package:food_user_application/features/business_settings/data/business_settings_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _showOtp = false;
  bool _isSubmitting = false;
  String? _errorText;

  final FocusNode _mobileFocusNode = FocusNode();
  final TextEditingController _mobileController = TextEditingController();

  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  Timer? _resendTimer;
  int _resendSeconds = 45;

  /// Set while the code comes from Firebase Phone Authentication.
  FirebasePhoneVerification? _firebase;

  /// Firebase codes are 6 digits; our SMS OTP is 4.
  int get _otpLength =>
      _firebase != null ? FirebasePhoneVerification.codeLength : 4;

  @override
  void initState() {
    super.initState();
    _mobileFocusNode.addListener(() => setState(() {}));
    _otpFocusNode.addListener(() => setState(() {}));
  }

  void _startTimer() {
    _resendSeconds = 45;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds > 0) {
        setState(() => _resendSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _mobileFocusNode.dispose();
    _mobileController.dispose();
    _otpFocusNode.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    _detachFirebase();
    super.dispose();
  }

  void _detachFirebase() {
    _firebase?.onAutoVerified = null;
    _firebase?.onFailed = null;
  }

  /// `login.otpProvider` from the public Business Settings; Firebase unless the
  /// admin chose SMS (also when the settings cannot be fetched).
  Future<bool> _useFirebaseOtp() async {
    try {
      final settings = await ref
          .read(restaurantBusinessSettingsProvider.future)
          .timeout(const Duration(seconds: 5));
      return settings.useFirebaseOtp;
    } catch (_) {
      // Settings unreachable: keep the normal OTP login rather than Firebase.
      return false;
    }
  }

  String get _phone => _mobileController.text.trim();

  bool get _isPhoneValid => RegExp(r'^[6-9]\d{9}$').hasMatch(_phone);

  Future<void> _onLoginPressed() async {
    if (!_isPhoneValid) {
      setState(() => _errorText = 'Enter a valid 10-digit mobile number');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    if (await _useFirebaseOtp()) {
      await _sendFirebaseCode();
      return;
    }
    if (!mounted) return;
    try {
      await ref.read(authControllerProvider.notifier).requestOtp(_phone);
      if (!mounted) return;
      setState(() {
        _detachFirebase();
        _firebase = null;
        _showOtp = true;
      });
      _startTimer();
      _otpFocusNode.requestFocus();
    } catch (e) {
      if (mounted) setState(() => _errorText = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Firebase sends a 6-digit code.
  Future<void> _sendFirebaseCode() async {
    if (!mounted) return;
    _detachFirebase();
    final verification = FirebasePhoneVerification(_phone);
    final result = await verification.send();
    if (!mounted) return;
    if (result.status == FirebaseCodeStatus.failed) {
      setState(() {
        _isSubmitting = false;
        _errorText = result.message;
      });
      return;
    }
    verification.onAutoVerified = (credential) {
      if (mounted) _signInWithFirebase(credential);
    };
    verification.onFailed = (message) {
      if (mounted && !_isSubmitting) setState(() => _errorText = message);
    };
    setState(() {
      _firebase = verification;
      _isSubmitting = false;
      _showOtp = true;
      _otpController.clear();
    });
    _startTimer();
    final auto = result.credential;
    if (auto != null) {
      await _signInWithFirebase(auto);
    } else {
      _otpFocusNode.requestFocus();
    }
  }

  Future<void> _signInWithFirebase(PhoneAuthCredential credential) async {
    if (_isSubmitting) return;
    final smsCode = credential.smsCode;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
      if (smsCode != null && smsCode.length == _otpLength) {
        _otpController.text = smsCode;
      }
    });
    try {
      final idToken = await FirebasePhoneVerification.idTokenFor(credential);
      await ref
          .read(authControllerProvider.notifier)
          .firebaseLogin(phone: _phone, idToken: idToken);
      if (!mounted) return;
      await _routeAfterAuth();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorText = describeFirebaseAuthError(e);
          _otpController.clear();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _errorText = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _onResendPressed() async {
    if (_resendSeconds > 0 || _isSubmitting) return;
    final firebase = _firebase;
    if (firebase != null) {
      setState(() {
        _isSubmitting = true;
        _errorText = null;
      });
      final result = await firebase.send(resend: true);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      switch (result.status) {
        case FirebaseCodeStatus.failed:
          setState(() => _errorText = result.message);
        case FirebaseCodeStatus.autoVerified:
          await _signInWithFirebase(result.credential!);
        case FirebaseCodeStatus.sent:
          _startTimer();
      }
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).requestOtp(_phone);
      if (mounted) _startTimer();
    } catch (e) {
      if (mounted) setState(() => _errorText = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _onBackPressed() {
    _detachFirebase();
    setState(() {
      _firebase = null;
      _showOtp = false;
      _errorText = null;
      _otpController.clear();
    });
  }

  Future<void> _onVerifyPressed() async {
    // Auto-verify on the last digit can fire while a request is in flight.
    if (_isSubmitting) return;
    if (_otpController.text.length != _otpLength) {
      setState(() => _errorText = 'Enter the $_otpLength-digit code');
      return;
    }
    final firebase = _firebase;
    if (firebase != null) {
      final PhoneAuthCredential credential;
      try {
        credential = firebase.credentialFor(_otpController.text);
      } on FirebaseAuthException catch (e) {
        setState(() => _errorText = describeFirebaseAuthError(e));
        return;
      }
      await _signInWithFirebase(credential);
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .verifyOtp(phone: _phone, otp: _otpController.text);
      if (!mounted) return;
      await _routeAfterAuth();
    } catch (e) {
      if (mounted) setState(() => _errorText = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// The server's text for a refused sign-up (`POST /food/restaurant/register`
  /// answers 403 with it while self registration is off).
  static const _signUpClosedMessage =
      'Restaurant sign-up is closed right now. Please contact Fudron to list '
      'your restaurant.';

  /// `restaurant.selfRegistration` from the public Business Settings; true
  /// (today's behaviour) until they load or when they cannot be fetched.
  bool get _selfRegistration =>
      ref.watch(restaurantBusinessSettingsProvider).value?.selfRegistration ??
      true;

  Future<bool> _selfRegistrationOpen() async {
    try {
      final settings = await ref
          .read(restaurantBusinessSettingsProvider.future)
          .timeout(const Duration(seconds: 5));
      return settings.selfRegistration;
    } catch (_) {
      return true;
    }
  }

  Future<void> _routeAfterAuth() async {
    final state = ref.read(authControllerProvider);
    switch (state) {
      case AuthAuthenticated():
        context.go('/orders');
      case AuthNeedsRegistration(:final phone):
        // No sign-up form while restaurant self registration is off.
        if (!await _selfRegistrationOpen()) {
          if (mounted) setState(() => _errorText = _signUpClosedMessage);
          return;
        }
        if (!mounted) return;
        context.go('/register', extra: phone);
      case AuthPendingApproval(:final message):
        context.go(
          '/application-status',
          extra: {'status': 'pending', 'message': message, 'phone': _phone},
        );
      case AuthRejected(:final message, :final phone):
        context.go(
          '/application-status',
          extra: {
            'status': 'rejected',
            'message': message,
            'phone': phone.isNotEmpty ? phone : _phone,
          },
        );
      default:
        break;
    }
  }

  String _messageFor(Object e) {
    return apiErrorMessage(e, 'Something went wrong. Please try again.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F2),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCurvedImage('assets/image/onboard3.jpeg'),
            // Form keeps a readable width on tablets.
            ResponsiveCenter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 8.0,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _showOtp ? _buildOtpForm() : _buildLoginForm(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurvedImage(String assetPath) {
    // Clamped so a landscape phone keeps room for the form and a tall tablet
    // doesn't get a giant header.
    final headerHeight = (MediaQuery.sizeOf(context).height * 0.4).clamp(
      200.0,
      440.0,
    );
    return SizedBox(
      height: headerHeight,
      child: Stack(
        children: [
          ClipPath(
            clipper: _OrangeClipperAuth(),
            child: Container(
              height: headerHeight,
              width: double.infinity,
              color: AppColors.primary,
            ),
          ),
          ClipPath(
            clipper: _ImageClipperAuth(),
            child: Image.asset(
              assetPath,
              height: headerHeight * 0.95,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          if (_showOtp)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 12,
              left: 20,
              child: GestureDetector(
                onTap: _onBackPressed,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back, color: AppColors.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      key: const ValueKey('login'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Partner Login',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Login with your registered mobile number to manage your restaurant',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 32),
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _errorText != null
                  ? AppColors.error
                  : (_mobileFocusNode.hasFocus
                        ? AppColors.primary
                        : Colors.black12),
              width: _mobileFocusNode.hasFocus ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              const Icon(Icons.phone, color: AppColors.primary, size: 20),
              const SizedBox(width: 12),
              const Text(
                '+91',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 8),
              Container(width: 1, height: 24, color: Colors.black12),
              Expanded(
                child: TextField(
                  controller: _mobileController,
                  focusNode: _mobileFocusNode,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  onSubmitted: (_) => _onLoginPressed(),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.only(left: 12),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    filled: false,
                    hintText: 'Enter your mobile number',
                    hintStyle: TextStyle(fontSize: 14, color: Colors.black38),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 8),
          Text(
            _errorText!,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _onLoginPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isSubmitting
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        'Send OTP',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
          ),
        ),
        // The sign-up hint, only while restaurants may sign up themselves.
        if (_selfRegistration) ...[
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF4F1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    "New restaurant partner? Just verify your number — we'll take you "
                    "straight into the sign-up form if you don't have an account yet.",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildOtpForm() {
    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
            children: [
              const TextSpan(text: 'Verify Your '),
              TextSpan(
                text: 'Number',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter the code sent to',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              '+91 $_phone',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _onBackPressed,
              child: Icon(
                Icons.edit_square,
                color: AppColors.primary,
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Stack(
          children: [
            Opacity(
              opacity: 0.0,
              child: TextField(
                controller: _otpController,
                focusNode: _otpFocusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_otpLength),
                ],
                maxLength: _otpLength,
                onChanged: (_) {
                  setState(() => _errorText = null);
                  if (_otpController.text.length == _otpLength) {
                    _onVerifyPressed();
                  }
                },
              ),
            ),
            // Boxes shrink on narrow screens (six 46px boxes overflow 320dp).
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 6.0;
                final fitWidth =
                    (constraints.maxWidth - gap * (_otpLength - 1)) /
                    _otpLength;
                final boxWidth = math.min(
                  _otpLength > 4 ? 46.0 : 60.0,
                  fitWidth,
                );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_otpLength, (index) {
                    String digit = '';
                    if (index < _otpController.text.length) {
                      digit = _otpController.text[index];
                    }
                    bool isFocused =
                        _otpController.text.length == index ||
                        (_otpController.text.length == _otpLength &&
                            index == _otpLength - 1);
                    bool hasFocusNode = _otpFocusNode.hasFocus;

                    return GestureDetector(
                      onTap: () => _otpFocusNode.requestFocus(),
                      child: Container(
                        // Six boxes have to fit the same row as four.
                        width: boxWidth,
                        height: _otpLength > 4 ? 52 : 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _errorText != null
                                ? AppColors.error
                                : ((isFocused && hasFocusNode)
                                      ? AppColors.primary
                                      : Colors.black12),
                            width: (isFocused && hasFocusNode) ? 1.5 : 1.0,
                          ),
                        ),
                        child: Center(
                          child: digit.isNotEmpty
                              ? Text(
                                  digit,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : ((isFocused && hasFocusNode)
                                    ? Text(
                                        '|',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w300,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.circle,
                                        size: 8,
                                        color: Colors.black26,
                                      )),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ],
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorText!,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 10),
        Center(
          child: _resendSeconds > 0
              ? RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                    children: [
                      const TextSpan(text: "Didn't receive the code? "),
                      TextSpan(
                        text:
                            'Resend in 00:${_resendSeconds.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              : GestureDetector(
                  onTap: _onResendPressed,
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                      children: [
                        const TextSpan(text: "Didn't receive the code? "),
                        TextSpan(
                          text: 'Resend OTP',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF4F1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Secure & Safe',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "We'll never share your number\nwith anyone.",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _onVerifyPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isSubmitting
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        'Verify & Continue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ImageClipperAuth extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 90);

    var firstControlPoint = Offset(size.width * 0.3, size.height - 20);
    var firstEndPoint = Offset(size.width * 0.6, size.height - 30);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    var secondControlPoint = Offset(size.width * 0.85, size.height - 40);
    var secondEndPoint = Offset(size.width, size.height - 20);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _OrangeClipperAuth extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 90);

    var firstControlPoint = Offset(size.width * 0.3, size.height - 30);
    var firstEndPoint = Offset(size.width * 0.6, size.height - 50);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    var secondControlPoint = Offset(size.width * 0.85, size.height - 70);
    var secondEndPoint = Offset(size.width, size.height - 50);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
