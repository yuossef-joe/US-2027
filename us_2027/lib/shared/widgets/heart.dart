import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Classic parametric heart. Returns a point roughly in x ∈ [-16, 16],
/// y ∈ [-17, 12] (screen orientation: y grows downwards).
Offset heartPoint(double t) {
  final s = math.sin(t);
  final x = 16 * s * s * s;
  final y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t);
  return Offset(x, -y);
}

Path heartPath(Size size) {
  final path = Path();
  final scale = size.width / 34;
  final center = Offset(size.width / 2, size.height / 2 + scale * 2.5);
  const steps = 120;
  for (var i = 0; i <= steps; i++) {
    final p = center + heartPoint(2 * math.pi * i / steps) * scale;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// A glowing heart.
class GlowHeart extends StatelessWidget {
  const GlowHeart({super.key, required this.size, required this.color, this.glow = 1});

  final double size;
  final Color color;
  final double glow;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(size: Size.square(size), painter: _HeartPainter(color, glow)),
      );
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(this.color, this.glow);

  final Color color;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final path = heartPath(size);
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.55 * glow.clamp(0, 1))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!, color],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_HeartPainter old) => old.color != color || old.glow != glow;
}
