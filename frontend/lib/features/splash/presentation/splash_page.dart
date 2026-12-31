/// Shown once per cold app start - not gated on auth/session resolution,
/// just a fixed-duration brand moment before routing to /feed.
///
/// Timing (standard Flutter splash conventions, nothing exotic):
///  0ms    - logo starts fading + scaling in
///  600ms  - logo settled, staff-line motif starts drawing in
///  900ms  - staff line settled
///  ~1600ms onward - brief hold
///  2200ms - navigate to /feed (StatefulShellRoute root)
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/auth/auth_notifier.dart';

import '../../../Core/theme/app_colors.dart';
import '../../../Core/theme/staff_line_divider.dart';
import '../../navigation/presentation/nav_destinations.dart';

// Replace / verify these imports match your project structure:
// import 'package:your_app/core/constants/app_colors.dart';
// import 'package:your_app/features/auth/providers/auth_providers.dart';
// import 'package:your_app/features/common/widgets/staff_line_divider.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _pulseController;

  // Intro choreography
  late final Animation<double> _backgroundFade;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoTranslationY;

  // Cinematic aura / glow
  late final Animation<double> _haloEntrance;

  // Music Staff reveal
  late final Animation<double> _staffExpand;
  late final Animation<double> _staffOpacity;

  // Durations
  static const _introDuration = Duration(milliseconds: 2200);
  static const _minHoldDuration = Duration(milliseconds: 800);

  late final Animation<double> _haloFade;
  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: _introDuration,
    );

    // Continuous subtle breathing loop (keeps screen alive if auth/network delays)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // ------------------------------------------------------------
    // 1. BACKGROUND WARMTH
    // ------------------------------------------------------------
    _backgroundFade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.40, curve: Curves.easeOut),
    );

    // ------------------------------------------------------------
    // 2. LOGO CINEMATIC ENTRANCE & SLOW PUSH-IN
    // ------------------------------------------------------------
    _logoOpacity = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.08, 0.45, curve: Curves.easeInCubic),
    );

    // Initial scale burst into an ultra-slow theatrical push-in
    _logoScale = TweenSequence<double>([
      // Stage 1: Swift emergence from depth
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.72,
          end: 1.05,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      // Stage 2: Settle onto base focal plane
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.05,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 15,
      ),
      // Stage 3: Slow Netflix-style cinematic drift forward
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 1.04,
        ).chain(CurveTween(curve: Curves.linear)),
        weight: 40,
      ),
    ]).animate(_mainController);

    // Floating upward into position
    _logoTranslationY = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 30.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: -4.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45,
      ),
    ]).animate(_mainController);

    // ------------------------------------------------------------
    // 3. GLOW & RADIAL AURA
    // ------------------------------------------------------------
    _haloEntrance = Tween<double>(begin: 0.3, end: 1.25).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.05, 0.55, curve: Curves.easeOutQuart),
      ),
    );

    // ------------------------------------------------------------
    // 4. MUSICAL STAFF UNFURL (Drawn out horizontally like notation)
    // ------------------------------------------------------------
    _staffExpand = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.48, 0.88, curve: Curves.easeOutExpo),
      ),
    );

    _staffOpacity = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.48, 0.72, curve: Curves.easeIn),
    );

    // Start animations
    _mainController.forward();
    _pulseController.repeat(reverse: true);

    // Fades the halo in during logo entry, then dissolves it completely to 0.0
    _haloFade = TweenSequence<double>([
      // 1. Aura blooms in
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      // 2. Holds briefly at peak
      TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 25),
      // 3. Completely dissolves out to transparent
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 40,
      ),
    ]).animate(_mainController);

    // Coordinate minimum display time with authentication
    _coordinateRouting();
  }

  Future<void> _coordinateRouting() async {
    // Web: Skip 3-second splash animation hold and route immediately
    if (kIsWeb) {
      try {
        final authState = await ref.read(authProvider.future);
        if (!mounted) return;
        final currentRoute = GoRouterState.of(context).matchedLocation;
        if (currentRoute == '/splash' || currentRoute == '/') {
          context.go(
            authState.isAuthenticated
                ? defaultDestinationForRole(authState.role)
                : '/role-select',
          );
        }
      } catch (_) {
        if (mounted) context.go('/role-select');
      }
      return;
    }

    // Mobile: Standard 3-second animated brand moment
    final minTimer = Future.delayed(_introDuration + _minHoldDuration);

    final authCheck = () async {
      try {
        final authState = await ref.read(authProvider.future);
        debugPrint("SPLASH AUTH STATE: $authState");
        debugPrint(
          "SPLASH AUTH STATE: isAuthenticated = ${authState.isAuthenticated}",
        );
        return authState.isAuthenticated;
      } catch (error, stack) {
        debugPrint("SPLASH AUTH FAILED WITH ERROR: $error");
        debugPrint("SPLASH AUTH STACKTRACE:\n$stack");
        return false;
      }
    }();
    debugPrint("AUTH CHECK FROM SPLASH: $authCheck");

    final results = await Future.wait([minTimer, authCheck]);
    final bool isSignedIn = results[1] as bool;
    debugPrint("SPLASH: isSignedIn = $isSignedIn");
    if (!mounted) return;

    final currentRoute = GoRouterState.of(context).matchedLocation;
    debugPrint("SPLASH: Current matched location = $currentRoute");

    if (currentRoute == '/splash' || currentRoute == '/') {
      if (isSignedIn) {
        debugPrint("SPLASH: Navigating to /feed");
        context.go(defaultDestinationForRole(ref.read(currentRoleProvider)));
      } else {
        debugPrint("SPLASH: Navigating to /role-select");
        context.go('/role-select');
      }
    } else {
      debugPrint("SPLASH: Preserving active deep-link route: $currentRoute");
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("\n\n\n\nSPLASH PAGE BUILD INITIATED\n\n\n\n");
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: AnimatedBuilder(
        animation: Listenable.merge([_mainController, _pulseController]),
        builder: (context, _) {
          // Subtle harmonic breathing added to the halo
          final double pulseValue = math.sin(_pulseController.value * math.pi);
          final double ambientGlowRadius = 75.0 + (pulseValue * 15.0);
          final double ambientGlowOpacity = 0.18 + (pulseValue * 0.08);

          return FadeTransition(
            opacity: _backgroundFade,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ------------------------------------------------
                  // LOGO + RADIAL AURA
                  // ------------------------------------------------
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // ------------------------------------------------
                      // 1. RADIAL AURA BLOOM (Fades in, then dissolves to 0.0)
                      // ------------------------------------------------
                      if (_haloFade.value > 0.001)
                        Transform.scale(
                          scale: _haloEntrance.value,
                          child: Opacity(
                            opacity: (_haloFade.value * ambientGlowOpacity)
                                .clamp(0.0, 1.0),
                            child: Container(
                              width: 170,
                              height: 170,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.navy.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: ambientGlowRadius,
                                    spreadRadius: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                      // ------------------------------------------------
                      // 2. ACADEMY LOGO
                      // ------------------------------------------------
                      Transform.translate(
                        offset: Offset(0, _logoTranslationY.value),
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: Opacity(
                            opacity: _logoOpacity.value,
                            child: Image.asset(
                              'assets/app_logo.png',
                              width: 240,
                              height: 240,
                              errorBuilder: (context, error, stackTrace) {
                                debugPrint('SPLASH LOGO ERROR: $error');
                                return const Icon(
                                  Icons.music_note_rounded,
                                  size: 120,
                                  color: AppColors.navy,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ------------------------------------------------
                  // STAFF LINE (Unfurls symmetrically like sheet music)
                  // ------------------------------------------------
                  Transform.scale(
                    scaleX: _staffExpand.value,
                    child: Opacity(
                      opacity: _staffOpacity.value,
                      child: const StaffLineDivider(width: 86),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
