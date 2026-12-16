import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_application/core/providers/core_providers.dart';
import 'package:food_user_application/core/services/update_service.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_controller.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';

// Fudron brand colours (from the logo).
const _brandRed = Color(0xFFEF3A25);
const _brandOrange = Color(0xFFFF7A2F);
const _ink = Color(0xFF1F1F1F);

/// Fudron Vendor splash: the logo pops in over soft pulsing rings, then the app
/// name and tagline rise in.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  /// One-shot entrance (logo pop, text rise).
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  /// Looping pulse behind the logo + gentle "breathing" of the logo.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
  );
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
  );
  late final Animation<double> _textReveal = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();

    // Check app update
    UpdateService.checkForUpdate();

    // Hide status bar during splash
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.bottom],
    );

    _startSplash();
  }

  Future<void> _startSplash() async {
    await Future.delayed(const Duration(milliseconds: 1800));

    if (!mounted) return;

    await _resolveDestination();
  }

  Future<void> _resolveDestination() async {
    await ref.read(authControllerProvider.notifier).checkSession();

    if (!mounted) return;

    switch (ref.read(authControllerProvider)) {
      case AuthAuthenticated():
        context.go('/orders');

      case AuthPendingApproval(:final message):
        context.go(
          '/application-status',
          extra: {'status': 'pending', 'message': message},
        );

      case AuthRejected(:final message):
        context.go(
          '/application-status',
          extra: {'status': 'rejected', 'message': message},
        );

      default:
        final hasSeenOnboarding = await ref
            .read(tokenStorageProvider)
            .hasSeenOnboarding;

        if (!mounted) return;

        context.go(hasSeenOnboarding ? '/login' : '/onboarding');
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();

    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Scales with the screen, capped so tablets don't get a giant logo.
    final logoSize = math.min(
      math.min(size.shortestSide * 0.62, 300.0),
      size.height * 0.45,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Warm glow in the centre.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 0.9,
                colors: [Color(0xFFFFF1EA), Colors.white],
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
                    SizedBox(
                      width: logoSize * 1.35,
                      height: logoSize * 1.35,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_intro, _loop]),
                        builder: (context, _) {
                          final breathe =
                              1 + 0.025 * math.sin(_loop.value * 2 * math.pi);
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              // Two staggered pulse rings.
                              for (final offset in const [0.0, 0.5])
                                _PulseRing(
                                  progress: (_loop.value + offset) % 1.0,
                                  size: logoSize,
                                  visibility: _logoFade.value,
                                ),
                              Opacity(
                                opacity: _logoFade.value,
                                child: Transform.scale(
                                  scale:
                                      (0.55 + 0.45 * _logoScale.value) *
                                      breathe,
                                  child: Container(
                                    width: logoSize,
                                    height: logoSize,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: _brandRed.withValues(
                                            alpha: 0.18,
                                          ),
                                          blurRadius: 40,
                                          spreadRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/image/logo.png',
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedBuilder(
                      animation: _textReveal,
                      builder: (context, child) => Opacity(
                        opacity: _textReveal.value,
                        child: Transform.translate(
                          offset: Offset(0, 24 * (1 - _textReveal.value)),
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
                              'Fudron Vendor',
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
                            'Manage orders. Grow your restaurant.',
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
          // Bottom: animated brand progress bar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(48, 0, 48, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: AnimatedBuilder(
                      animation: _loop,
                      builder: (context, _) =>
                          _ShimmerBar(progress: _loop.value),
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

class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.progress,
    required this.size,
    required this.visibility,
  });

  final double progress;
  final double size;
  final double visibility;

  @override
  Widget build(BuildContext context) {
    final scale = 0.9 + 0.45 * progress;
    final opacity = (1 - progress) * 0.35 * visibility;
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _brandRed.withValues(alpha: opacity),
            width: 3,
          ),
          color: _brandOrange.withValues(alpha: opacity * 0.25),
        ),
      ),
    );
  }
}

/// Thin rounded track with a brand-gradient segment sliding across it.
class _ShimmerBar extends StatelessWidget {
  const _ShimmerBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final segment = width * 0.38;
        final left = -segment + (width + segment) * progress;
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 5,
            child: Stack(
              children: [
                Container(color: const Color(0xFFF3E4DE)),
                Positioned(
                  left: left,
                  width: segment,
                  top: 0,
                  bottom: 0,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_brandRed, _brandOrange],
                      ),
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
}
