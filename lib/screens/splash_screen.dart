import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../services/download_service.dart';
import '../services/niconico_service.dart';
import '../services/preferences_service.dart';
import '../services/transcript_service.dart';
import 'home_shell.dart';

/// Choreographed startup: layered forest backdrop with a soft radial lime
/// glow, then a staggered reveal — a lime dot springs in, the wordmark
/// tightens into focus, the tagline rises, a hairline lime divider draws,
/// and the progress line fills toward home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.preferences,
    required this.niconicoService,
    required this.downloadService,
    this.transcriptService,
  });

  final PreferencesService preferences;
  final NiconicoService niconicoService;
  final DownloadService downloadService;
  final TranscriptService? transcriptService;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _glow;
  late final Animation<double> _dotScale;
  late final Animation<double> _dotOpacity;
  late final Animation<double> _wordOpacity;
  late final Animation<Offset> _wordSlide;
  late final Animation<double> _wordScale;
  late final Animation<double> _letterSpacing;
  late final Animation<double> _tagOpacity;
  late final Animation<Offset> _tagSlide;
  late final Animation<double> _divider;
  late final Animation<double> _progress;
  late final Animation<double> _fromOpacity;
  late final Animation<double> _forNiconicoOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    Animation<double> interval(double start, double end, Curve curve) =>
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: curve),
        );

    _glow = interval(0.0, 0.55, Curves.easeOutCubic);

    _dotScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.42, curve: Curves.elasticOut),
      ),
    );
    _dotOpacity = interval(0.0, 0.25, Curves.easeOut);

    _wordOpacity = interval(0.16, 0.52, Curves.easeOut);
    _wordSlide = Tween<Offset>(
      begin: const Offset(0, 0.34),
      end: Offset.zero,
    ).animate(interval(0.16, 0.52, Curves.easeOutCubic));
    _wordScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      interval(0.16, 0.52, Curves.easeOutCubic),
    );
    // Cinematic tracking: the wordmark arrives loose in space, then tightens into place.
    _letterSpacing = Tween<double>(begin: 6.0, end: -1.4).animate(
      interval(0.14, 0.55, Curves.easeOutCubic),
    );

    _tagOpacity = interval(0.38, 0.68, Curves.easeOut);
    _tagSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(interval(0.38, 0.68, Curves.easeOutCubic));

    _divider = interval(0.55, 0.80, Curves.easeOutQuart);

    _progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.97, curve: Curves.easeOutQuint),
      ),
    );

    _fromOpacity = interval(0.55, 0.78, Curves.easeOut);
    _forNiconicoOpacity = interval(0.72, 0.95, Curves.easeOut);

    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _openHome();
      }
    });
  }

  Future<void> _openHome() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: HomeShell(
            preferences: widget.preferences,
            niconicoService: widget.niconicoService,
            downloadService: widget.downloadService,
            transcriptService: widget.transcriptService,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The app shell is light; the splash is dark — flip status icons here.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.forestDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.0, -0.42),
              radius: 1.45,
              colors: [
                Color(0xFF274134),
                AppColors.forest,
                AppColors.forestDeep,
              ],
              stops: [0.0, 0.52, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SplashBackdropPainter(progress: _glow),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 10),
                    _buildDot(),
                    const SizedBox(height: 26),
                    _buildWordmark(),
                    const SizedBox(height: 14),
                    _buildTagline(),
                    const SizedBox(height: 18),
                    _buildDivider(),
                    const Spacer(flex: 14),
                    _buildBottomBlock(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDot() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _dotOpacity.value,
          child: Transform.scale(
            scale: _dotScale.value,
            child: child,
          ),
        );
      },
      child: Container(
        width: 11,
        height: 11,
        decoration: const BoxDecoration(
          color: AppColors.lime,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x80D2F382),
              blurRadius: 18,
              spreadRadius: 1.5,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWordmark() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _wordOpacity.value,
          child: SlideTransition(
            position: _wordSlide,
            child: Transform.scale(
              scale: _wordScale.value,
              alignment: Alignment.center,
              child: Text(
                AppStrings.appName,
                style: TextStyle(
                  fontFamily: AppTheme.displayFontFamily,
                  fontSize: 46,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFF4F6F3),
                  letterSpacing: _letterSpacing.value,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTagline() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _tagOpacity.value,
          child: SlideTransition(
            position: _tagSlide,
            child: const Text(
              'Video, audio, and every word.',
              style: TextStyle(
                fontSize: 14.5,
                color: Color(0xFFB9CDC0),
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDivider() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: 62 * _divider.value,
          height: 2.5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: AppColors.lime,
          ),
        );
      },
    );
  }

  Widget _buildBottomBlock() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(48, 0, 48, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: _progress.value,
                  minHeight: 3,
                  backgroundColor: const Color(0x2EF4F6F3),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.lime,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Opacity(
              opacity: _fromOpacity.value,
              child: child,
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FROM',
                  style: TextStyle(
                    fontSize: 9,
                    color: Color(0x8CF4F6F3),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3.4,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  AppStrings.developerName,
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xCCF4F6F3),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Opacity(
              opacity: _forNiconicoOpacity.value,
              child: child,
            ),
            child: const Text(
              AppStrings.forNiconico,
              style: TextStyle(
                fontSize: 10,
                color: Color(0x66F4F6F3),
                fontWeight: FontWeight.w800,
                letterSpacing: 2.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft radial glow behind the wordmark + a slow ring expansion.
class _SplashBackdropPainter extends CustomPainter {
  const _SplashBackdropPainter({required this.progress});

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0) return;

    final center = Offset(size.width / 2, size.height * 0.36);
    final minEdge = math.min(size.width, size.height);

    // Wide lime-tinted radial glow
    final glowRadius = minEdge * (0.42 + 0.16 * t);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.lime.withValues(alpha: 0.16 * t),
          AppColors.lime.withValues(alpha: 0.05 * t),
          AppColors.lime.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
          Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // Secondary deeper green glow, offset
    final deepRadius = minEdge * 0.62;
    final deepPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0x331E4032),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.78, size.height * 0.12),
        radius: deepRadius,
      ));
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.12),
      deepRadius,
      deepPaint,
    );

    // Faint expanding brand ring
    final ringRadius = minEdge * (0.16 + 0.10 * t);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: 0.05 * (1 - t) + 0.04 * t);
    canvas.drawCircle(center, ringRadius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) =>
      oldDelegate.progress.value != progress.value;
}
