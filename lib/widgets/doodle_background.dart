import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'common.dart';

/// The background of every page: shop things and the Teenti tent, drawn as
/// thin lines. Faint enough to read text on top of it.
class DoodleBackground extends StatelessWidget {
  const DoodleBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? Theme.of(context).colorScheme.surface : Colors.white,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Painted once: what scrolls above it doesn't repaint it.
          RepaintBoundary(
            child: CustomPaint(
              painter: DoodlePainter(
                dark
                    ? Colors.white.withValues(alpha: 0.05)
                    : AppTheme.brand.withValues(alpha: 0.10),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Puts [DoodleBackground] behind each page. As part of the page, it moves
/// along when one page slides over another.
class DoodleTransitionsBuilder extends PageTransitionsBuilder {
  const DoodleTransitionsBuilder(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      inner.buildTransitions<T>(route, context, animation, secondaryAnimation,
          DoodleBackground(child: child));
}

class DoodlePainter extends CustomPainter {
  const DoodlePainter(this.color);

  final Color color;

  static const double _cell = 76;
  static const int _columns = 4;
  static const double _tileWidth = _cell * _columns;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    final tile = _tile();
    final tileHeight = _cell * (_doodles.length / _columns);
    for (var y = 0.0; y < size.height; y += tileHeight) {
      for (var x = 0.0; x < size.width; x += _tileWidth) {
        canvas
          ..save()
          ..translate(x, y)
          ..drawPicture(tile)
          ..restore();
      }
    }
    tile.dispose();
  }

  ui.Picture _tile() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < _doodles.length; i++) {
      final column = i % _columns;
      final row = i ~/ _columns;
      // Every other column sits lower, and each one is turned a little, so it
      // looks drawn by hand and not like a table.
      canvas
        ..save()
        ..translate(_cell * (column + 0.5),
            _cell * (row + (column.isOdd ? 0.62 : 0.38)))
        ..rotate(((i * 5) % 7 - 3) * math.pi / 40)
        ..translate(-18, -18);
      _doodles[i](canvas, line);
      canvas.restore();
    }
    return recorder.endRecording();
  }

  @override
  bool shouldRepaint(DoodlePainter old) => old.color != color;

  // ------------------------------------------- each one in a box of 36 x 36

  static final List<void Function(Canvas, Paint)> _doodles = [
    _tent, _basket, _coins, _receipt, //
    _tag, _phone, _tent, _bottle, //
    _barcode, _scale, _sack, _shop, //
    _note, _chart, _box, _tent, //
  ];

  static Path _poly(List<double> p, {bool close = false}) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    if (close) path.close();
    return path;
  }

  static RRect _rect(double l, double t, double r, double b, [double c = 3]) =>
      RRect.fromLTRBR(l, t, r, b, Radius.circular(c));

  static void _tent(Canvas c, Paint p) {
    const s = 34 / TentArrowPainter.w;
    final points = <double>[
      165, 0, 234, 92, 188, 92, 188, 131, 329, 321, 209, 321, //
      165, 249, 121, 321, 0, 321, 142, 131, 142, 92, 96, 92,
    ];
    c.drawPath(_poly([for (final v in points) 1 + v * s], close: true), p);
  }

  static void _basket(Canvas c, Paint p) {
    c
      ..drawPath(_poly([3, 15, 33, 15, 29, 32, 7, 32], close: true), p)
      ..drawPath(_poly([10, 15, 16, 4]), p)
      ..drawPath(_poly([26, 15, 20, 4]), p)
      ..drawPath(_poly([13, 20, 14, 27]), p)
      ..drawPath(_poly([18, 20, 18, 27]), p)
      ..drawPath(_poly([23, 20, 22, 27]), p);
  }

  static void _coins(Canvas c, Paint p) {
    c
      ..drawCircle(const Offset(13, 14), 10, p)
      ..drawPath(_poly([9, 10, 17, 10]), p)
      ..drawPath(_poly([13, 10, 13, 19]), p)
      ..drawArc(const Rect.fromLTRB(14, 13, 34, 33), -1.1, 4.0, false, p);
  }

  static void _receipt(Canvas c, Paint p) {
    c
      ..drawPath(
          _poly([7, 3, 29, 3, 29, 33, 25.3, 30, 21.7, 33, 18, 30, 14.3, 33, //
              10.7, 30, 7, 33], close: true),
          p)
      ..drawPath(_poly([12, 10, 24, 10]), p)
      ..drawPath(_poly([12, 16, 24, 16]), p)
      ..drawPath(_poly([12, 22, 18, 22]), p);
  }

  static void _tag(Canvas c, Paint p) {
    c
      ..drawPath(
          _poly([4, 5, 18, 4, 33, 19, 19, 33, 4, 18], close: true), p)
      ..drawCircle(const Offset(11, 11), 2.4, p);
  }

  static void _phone(Canvas c, Paint p) {
    c
      ..drawRRect(_rect(9, 2, 27, 34, 4), p)
      ..drawPath(_poly([16, 6, 20, 6]), p)
      ..drawPath(_poly([13, 18, 17, 22, 23, 14]), p);
  }

  static void _bottle(Canvas c, Paint p) {
    c
      ..drawPath(
          Path()
            ..moveTo(15, 3)
            ..lineTo(21, 3)
            ..lineTo(21, 10)
            ..quadraticBezierTo(27, 14, 27, 20)
            ..lineTo(27, 33)
            ..lineTo(9, 33)
            ..lineTo(9, 20)
            ..quadraticBezierTo(9, 14, 15, 10)
            ..close(),
          p)
      ..drawPath(_poly([9, 20, 27, 20]), p)
      ..drawPath(_poly([9, 27, 27, 27]), p);
  }

  static void _barcode(Canvas c, Paint p) {
    c
      ..drawPath(_poly([3, 12, 3, 7, 8, 7]), p)
      ..drawPath(_poly([28, 7, 33, 7, 33, 12]), p)
      ..drawPath(_poly([33, 24, 33, 29, 28, 29]), p)
      ..drawPath(_poly([8, 29, 3, 29, 3, 24]), p);
    for (final x in const [9.0, 13.0, 18.0, 22.0, 27.0]) {
      c.drawPath(_poly([x, 12, x, 24]), p);
    }
  }

  static void _scale(Canvas c, Paint p) {
    c
      ..drawPath(_poly([4, 8, 32, 8]), p)
      ..drawArc(const Rect.fromLTRB(5, 1, 31, 15), 0, math.pi, false, p)
      ..drawRRect(_rect(8, 15, 28, 33), p)
      ..drawCircle(const Offset(18, 24), 5.5, p)
      ..drawPath(_poly([18, 24, 20.5, 21]), p);
  }

  static void _sack(Canvas c, Paint p) {
    c
      ..drawPath(
          Path()
            ..moveTo(12, 10)
            ..cubicTo(2, 18, 3, 33, 10, 33)
            ..lineTo(26, 33)
            ..cubicTo(33, 33, 34, 18, 24, 10)
            ..close(),
          p)
      ..drawPath(_poly([12, 10, 9, 3, 18, 6, 27, 3, 24, 10]), p)
      ..drawPath(_poly([13, 22, 23, 22]), p);
  }

  static void _shop(Canvas c, Paint p) {
    c
      ..drawPath(_poly([7, 4, 29, 4, 33, 13, 3, 13], close: true), p)
      ..drawArc(const Rect.fromLTRB(3, 9, 13, 18), 0, math.pi, false, p)
      ..drawArc(const Rect.fromLTRB(13, 9, 23, 18), 0, math.pi, false, p)
      ..drawArc(const Rect.fromLTRB(23, 9, 33, 18), 0, math.pi, false, p)
      ..drawPath(_poly([6, 18, 6, 33, 30, 33, 30, 18]), p)
      ..drawPath(_poly([19, 33, 19, 23, 26, 23, 26, 33]), p);
  }

  static void _note(Canvas c, Paint p) {
    c
      ..drawRRect(_rect(2, 9, 34, 27), p)
      ..drawCircle(const Offset(18, 18), 4.5, p)
      ..drawPath(_poly([7, 14, 7, 14.1]), p)
      ..drawPath(_poly([29, 22, 29, 22.1]), p);
  }

  static void _chart(Canvas c, Paint p) {
    c
      ..drawPath(_poly([4, 4, 4, 32, 33, 32]), p)
      ..drawPath(_poly([9, 25, 16, 17, 22, 21, 31, 9]), p)
      ..drawPath(_poly([25, 9, 31, 9, 31, 15]), p);
  }

  static void _box(Canvas c, Paint p) {
    c
      ..drawPath(_poly([18, 3, 32, 10, 32, 26, 18, 33, 4, 26, 4, 10], close: true), p)
      ..drawPath(_poly([4, 10, 18, 17, 32, 10]), p)
      ..drawPath(_poly([18, 17, 18, 33]), p);
  }
}
