import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_application/core/services/update_service.dart';

import '../../../auth/application/auth_controller.dart';
import '../../../auth/application/auth_state.dart';

// Fudron brand colours (from the logo).
const _brandRed = Color(0xFFEF3A25);
const _brandOrange = Color(0xFFFF7A2F);
const _ink = Color(0xFF1F1F1F);

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  bool _animationDone = false;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  /// Drives the scooter on the road and the idle bob of the logo.
  late final AnimationController _ride = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  late final Animation<double> _slide = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
  );

  /// Speed lines grow while the logo is moving, then fade once it stops.
  late final Animation<double> _streaks = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 35),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 50),
  ]).animate(CurvedAnimation(parent: _intro, curve: const Interval(0.0, 0.75)));

  late final Animation<double> _textReveal = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.5, 1.0, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();

    UpdateService.checkForUpdate();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.bottom],
    );

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;

      _animationDone = true;
      _tryNavigate();
    });
  }

  void _tryNavigate() {
    if (!mounted || !_animationDone) return;

    final authState = ref.read(authControllerProvider);

    if (authState is AuthInitial || authState is AuthLoading) {
      return;
    }

    context.go('/onboarding');
  }

  @override
  void dispose() {
    _intro.dispose();
    _ride.dispose();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(
      authControllerProvider,
      (previous, next) => _tryNavigate(),
    );

    final size = MediaQuery.sizeOf(context);
    // Height cap keeps logo + title clear of the road strip in landscape.
    final logoSize = math.min(
      math.min(size.shortestSide * 0.62, size.height * 0.45),
      300.0,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xFFFFF3EC)],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: Listenable.merge([_intro, _ride]),
                      builder: (context, _) {
                        // Rides in from off-screen left, then idles with a tiny
                        // bob like a scooter on the road.
                        final dx = -(size.width * 0.75) * (1 - _slide.value);
                        final bob = _intro.isCompleted
                            ? 2.5 * math.sin(_ride.value * 4 * math.pi)
                            : 0.0;
                        return SizedBox(
                          width: logoSize * 1.3,
                          height: logoSize,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              // Speed lines trailing on the left.
                              Positioned(
                                left: 0,
                                child: Opacity(
                                  opacity: _streaks.value * _fade.value,
                                  child: _SpeedLines(
                                    width: logoSize * 0.45 * _streaks.value,
                                  ),
                                ),
                              ),
                              Transform.translate(
                                offset: Offset(dx, bob),
                                child: Opacity(
                                  opacity: _fade.value,
                                  child: Image.asset(
                                    'assets/image/logo.png',
                                    width: logoSize,
                                    height: logoSize,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: _textReveal,
                      builder: (context, child) => Opacity(
                        opacity: _textReveal.value,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - _textReveal.value)),
                          child: child,
                        ),
                      ),
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (rect) => const LinearGradient(
                              colors: [_brandRed, _brandOrange],
                            ).createShader(rect),
                            child: const Text(
                              'Fudron Partner',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Deliver more. Earn more.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: _ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Road with a scooter running along it (loading indicator).
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: AnimatedBuilder(
                      animation: _ride,
                      builder: (context, _) => _Road(progress: _ride.value),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedLines extends StatelessWidget {
  const _SpeedLines({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    Widget line(double factor, double thickness) => Container(
      width: math.max(0, width * factor),
      height: thickness,
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(thickness),
        gradient: LinearGradient(
          colors: [_brandOrange.withValues(alpha: 0), _brandRed],
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [line(0.7, 5), line(1.0, 6), line(0.5, 5)],
    );
  }
}

/// A dashed road; a scooter rides across it on loop.
class _Road extends StatelessWidget {
  const _Road({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const iconSize = 30.0;
        final width = constraints.maxWidth;
        final x = -iconSize + (width + iconSize) * progress;
        return SizedBox(
          height: iconSize + 10,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 2,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1DED6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              // Lane dashes moving the opposite way give a sense of speed.
              Positioned(
                left: 0,
                right: 0,
                bottom: 3,
                child: CustomPaint(
                  size: Size(width, 2),
                  painter: _DashPainter(shift: progress),
                ),
              ),
              Positioned(
                left: x,
                bottom: 6,
                child: const Icon(
                  Icons.delivery_dining_rounded,
                  size: iconSize,
                  color: _brandRed,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter({required this.shift});

  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 10.0, gap = 10.0;
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var x = -(shift * (dash + gap) * 3) % (dash + gap) - (dash + gap);
    while (x < size.width) {
      canvas.drawLine(
        Offset(math.max(0, x), size.height / 2),
        Offset(math.min(size.width, x + dash), size.height / 2),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.shift != shift;
}
