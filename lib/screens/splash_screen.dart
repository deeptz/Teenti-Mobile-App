import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Teenti splash: orange background, white tent-arrow logo, wordmark, slogan.
/// Shows for [duration], then fades to [next] (your sign-in / home switcher).
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.duration = const Duration(milliseconds: 2400),
  });

  final Widget next;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Curves.easeOut);

  late final Animation<double> _scale = Tween<double>(begin: 0.92, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack));

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => widget.next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppTheme.brand,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.brand,
        body: LayoutBuilder(
          builder: (context, box) {
            // Well-proportioned layout scaling with screen size
            final w = box.maxWidth;
            final logoWidth = w * 0.32;

            return Align(
              alignment: const Alignment(0, -0.04),
              child: FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(
                        size: Size(
                          logoWidth,
                          logoWidth * _TentArrowPainter.aspect,
                        ),
                        painter: const _TentArrowPainter(Colors.white),
                      ),
                      SizedBox(height: w * 0.045),
                      Text(
                        'Teenti',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: w * 0.11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                      SizedBox(height: w * 0.02),
                      Text(
                        'Hema la biashara yako',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: w * 0.034,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The Teenti logo: an arrow rising out of a tent. Drawn as a vector, so no
/// image file is needed and it stays sharp at any size.
class _TentArrowPainter extends CustomPainter {
  const _TentArrowPainter(this.color);

  final Color color;

  // Logo design size.
  static const double w = 329;
  static const double h = 321;
  static const double aspect = h / w;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / w, size.height / h);

    final path = Path()
      ..moveTo(165, 0) // arrow tip
      ..lineTo(234, 92) // arrow head, right
      ..lineTo(188, 92)
      ..lineTo(188, 131) // stem, right
      ..lineTo(329, 321) // tent, right edge
      ..lineTo(209, 321)
      ..lineTo(165, 249) // tent door
      ..lineTo(121, 321)
      ..lineTo(0, 321) // tent, bottom left
      ..lineTo(142, 131) // tent, left edge
      ..lineTo(142, 92) // stem, left
      ..lineTo(96, 92) // arrow head, left
      ..close();

    canvas.drawPath(path, Paint()..color = color);
    // A thin round-joined outline softens the corners like the design.
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TentArrowPainter old) => old.color != color;
}
