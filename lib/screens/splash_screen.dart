import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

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

class _SplashScreenState extends State<SplashScreen> {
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
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => widget.next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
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
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size(140, 140 * _TentArrowPainter.aspect),
                      painter: const _TentArrowPainter(Colors.white),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Teenti',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Hema la biashara yako',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
