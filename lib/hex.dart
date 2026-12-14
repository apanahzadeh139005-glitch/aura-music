import 'dart:math' as math;
import 'package:flutter/material.dart';

/// مسیر شش‌ضلعی با گوشه‌های گرد (رأس بالا)
Path hexPath(Offset center, double radius, {double corner = 0.16}) {
  final pts = <Offset>[
    for (var i = 0; i < 6; i++)
      Offset(
        center.dx + radius * math.cos(-math.pi / 2 + i * math.pi / 3),
        center.dy + radius * math.sin(-math.pi / 2 + i * math.pi / 3),
      ),
  ];
  final path = Path();
  for (var i = 0; i < 6; i++) {
    final prev = pts[(i + 5) % 6];
    final cur = pts[i];
    final next = pts[(i + 1) % 6];
    final a = Offset.lerp(cur, prev, corner)!;
    final b = Offset.lerp(cur, next, corner)!;
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
  }
  path.close();
  return path;
}

class HexClipper extends CustomClipper<Path> {
  final double corner;
  const HexClipper({this.corner = 0.16});

  @override
  Path getClip(Size size) => hexPath(
        size.center(Offset.zero),
        math.min(size.width, size.height) / 2,
        corner: corner,
      );

  @override
  bool shouldReclip(covariant HexClipper oldClipper) =>
      oldClipper.corner != corner;
}

/// حاشیه چرخان و درخشان دور شش‌ضلعی
class HexGlowBorderPainter extends CustomPainter {
  final Animation<double> spin;
  final List<Color> colors;
  final double strokeWidth;

  HexGlowBorderPainter({
    required this.spin,
    required this.colors,
    this.strokeWidth = 3,
  }) : super(repaint: spin);

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - strokeWidth;
    final path = hexPath(size.center(Offset.zero), radius);
    final rect = Offset.zero & size;
    final rotation = GradientRotation(spin.value * 2 * math.pi);

    final glowShader = SweepGradient(
      colors: [
        for (final c in colors) c.withValues(alpha: 0.45),
        colors.first.withValues(alpha: 0.45),
      ],
      transform: rotation,
    ).createShader(rect);

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 3
        ..shader = glowShader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final shader = SweepGradient(
      colors: [...colors, colors.first],
      transform: rotation,
    ).createShader(rect);

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant HexGlowBorderPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

/// موج‌های شش‌ضلعی که از دور عکس پخش می‌شن
class HexWavesPainter extends CustomPainter {
  final Animation<double> wave;
  final Animation<double> intensity;
  final Color color;

  HexWavesPainter({
    required this.wave,
    required this.intensity,
    required this.color,
  }) : super(repaint: Listenable.merge([wave, intensity]));

  @override
  void paint(Canvas canvas, Size size) {
    final k = intensity.value;
    if (k <= 0.01) return;

    final center = size.center(Offset.zero);
    final coverR = math.min(size.width, size.height) / 2;

    canvas.drawCircle(
      center,
      coverR * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.30 * k),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: coverR * 1.45)),
    );

    for (var i = 0; i < 4; i++) {
      final phase = (wave.value * 2 + i / 4) % 1.0;
      final e = Curves.easeOutCubic.transform(phase);
      final r = coverR * (1.04 + 0.36 * e);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 + 2.2 * (1 - phase)
        ..color = color.withValues(alpha: (1 - phase) * 0.45 * k);
      canvas.drawPath(hexPath(center, r), paint);
    }
  }

  @override
  bool shouldRepaint(covariant HexWavesPainter oldDelegate) =>
      oldDelegate.color != color;
}