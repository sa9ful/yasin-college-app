import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/college_info.dart';
import '../core/language.dart';
import 'home_screen.dart';

/// Opening animation: the logo grows in with a soft glow and a
/// rotating ring, the college name rises up, then the dashboard
/// fades and zooms in.
class SplashScreen extends StatefulWidget {
  const SplashScreen(
      {super.key, this.duration = const Duration(milliseconds: 2800)});

  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: widget.duration);
  late final AnimationController _ring =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
  );
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
  );
  late final Animation<double> _glow = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.4, 0.7, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.85, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _intro.forward().whenComplete(_openDashboard);
  }

  void _openDashboard() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (_, __, ___) => const HomeScreen(),
      transitionsBuilder: (_, anim, __, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 1.06, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ));
  }

  @override
  void dispose() {
    _intro.dispose();
    _ring.dispose();
    super.dispose();
  }

  Widget _rise(Animation<double> a, Widget child) => AnimatedBuilder(
        animation: a,
        builder: (_, c) => Opacity(
          opacity: a.value.clamp(0.0, 1.0),
          child: Transform.translate(
              offset: Offset(0, 24 * (1 - a.value)), child: c),
        ),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.splashGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              SizedBox(
                width: 230,
                height: 230,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Soft glow behind the logo.
                    AnimatedBuilder(
                      animation: _glow,
                      builder: (_, __) => Container(
                        width: 150 + 70 * _glow.value,
                        height: 150 + 70 * _glow.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            AppColors.primaryLight
                                .withValues(alpha: 0.35 * _glow.value),
                            AppColors.primaryLight.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                    // Rotating dotted ring.
                    FadeTransition(
                      opacity: _glow,
                      child: RotationTransition(
                        turns: _ring,
                        child: CustomPaint(
                          size: const Size(200, 200),
                          painter: _RingPainter(),
                        ),
                      ),
                    ),
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.4, end: 1.0).animate(_logoScale),
                        child: Container(
                          width: 160,
                          height: 160,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppColors.primary.withValues(alpha: 0.18),
                                blurRadius: 30,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Image.asset('assets/images/logo.png'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _rise(
                _title,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    bn ? CollegeInfo.nameBn : CollegeInfo.nameEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _rise(
                _subtitle,
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.sky,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    bn ? 'স্থাপিত ১৯৬৮' : 'Established 1968',
                    style:
                        const TextStyle(fontSize: 15, color: AppColors.primary),
                  ),
                ),
              ),
              const Spacer(flex: 2),
              FadeTransition(
                opacity: _subtitle,
                child: const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeTransition(
                opacity: _subtitle,
                child: Text(
                  bn ? 'লোড হচ্ছে…' : 'Loading…',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 14),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    const dots = 36;
    for (var i = 0; i < dots; i++) {
      final angle = 2 * math.pi * i / dots;
      final t = i / dots;
      final paint = Paint()
        ..color = Color.lerp(AppColors.primaryLight, AppColors.primary, t)!
            .withValues(alpha: 0.25 + 0.6 * t);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * radius,
        1.6 + 1.4 * t,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
