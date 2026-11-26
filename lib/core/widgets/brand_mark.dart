import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/brand.dart';

/// Original TAKA WAI mark: a lightning bolt with a green leaf inside a
/// rounded geometric tile. Drawn in code (same geometry as the launcher icon).
class BrandMark extends StatelessWidget {
  final double size;
  final bool tile;
  const BrandMark({super.key, this.size = 96, this.tile = true});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: BrandPainter(tile: tile)),
      );
}

class BrandPainter extends CustomPainter {
  final bool tile;
  BrandPainter({this.tile = true});

  static const boltPts = <Offset>[
    Offset(58, 12), Offset(28, 56), Offset(46, 56),
    Offset(38, 90), Offset(72, 42), Offset(54, 42), Offset(64, 12),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    if (tile) {
      final rr = RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(26));
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = Brand.gradient
              .createShader(const Rect.fromLTWH(0, 0, 100, 100)),
      );
      // subtle geometric ring
      canvas.drawCircle(
          const Offset(50, 50),
          40,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white.withValues(alpha: 0.18));
    }
    final bolt = Path()..moveTo(boltPts[0].dx, boltPts[0].dy);
    for (final p in boltPts.skip(1)) {
      bolt.lineTo(p.dx, p.dy);
    }
    bolt.close();
    canvas.drawPath(
        bolt,
        Paint()
          ..shader = const LinearGradient(
                  colors: [Colors.white, Brand.sky],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter)
              .createShader(const Rect.fromLTWH(20, 10, 60, 80)));
    // leaf at lower right
    final leaf = Path()
      ..moveTo(60, 88)
      ..quadraticBezierTo(56, 60, 88, 52)
      ..quadraticBezierTo(92, 82, 60, 88)
      ..close();
    canvas.drawPath(leaf, Paint()..color = Brand.green);
    canvas.drawPath(
        Path()
          ..moveTo(62, 85)
          ..quadraticBezierTo(70, 70, 84, 58),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(covariant BrandPainter old) => old.tile != tile;
}

/// Simple original empty-state illustration: plug + leaf + bolt.
class EmptyIllustration extends StatelessWidget {
  final double size;
  const EmptyIllustration({super.key, this.size = 120});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size, height: size, child: CustomPaint(painter: _EmptyPainter()));
}

class _EmptyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    canvas.drawCircle(const Offset(50, 52), 42,
        Paint()..color = Brand.blue.withValues(alpha: 0.08));
    canvas.drawCircle(const Offset(50, 52), 30,
        Paint()..color = Brand.blue.withValues(alpha: 0.10));
    final bolt = Path()..moveTo(54, 24);
    for (final p in const [Offset(38, 54), Offset(49, 54), Offset(44, 78), Offset(64, 46), Offset(53, 46), Offset(60, 24)]) {
      bolt.lineTo(p.dx, p.dy);
    }
    bolt.close();
    canvas.drawPath(bolt, Paint()..color = Brand.blue);
    canvas.save();
    canvas.translate(0, 0);
    canvas.rotate(-math.pi / 12);
    canvas.restore();
    final leaf = Path()
      ..moveTo(66, 82)
      ..quadraticBezierTo(62, 64, 84, 60)
      ..quadraticBezierTo(88, 80, 66, 82)
      ..close();
    canvas.drawPath(leaf, Paint()..color = Brand.green);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
