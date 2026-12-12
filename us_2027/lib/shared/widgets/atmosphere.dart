import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/celebration_colors.dart';

/// Soft champagne light from above, plus film grain on top of [child].
class Atmosphere extends StatelessWidget {
  const Atmosphere({super.key, required this.child, this.glow = 1, this.glowCenter = const Alignment(0, -0.85)});

  final Widget child;

  /// 0..1+ multiplier for the glow's strength.
  final double glow;
  final Alignment glowCenter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: glowCenter,
              radius: 1.1,
              colors: [
                c.champagne.withValues(alpha: (0.16 * glow).clamp(0, 1)),
                c.rose.withValues(alpha: (0.05 * glow).clamp(0, 1)),
                c.midnight.withValues(alpha: 0),
              ],
              stops: const [0, 0.4, 1],
            ),
          ),
        ),
        child,
        const GrainOverlay(),
      ],
    );
  }
}

/// Static film grain: drawn once, cached by its RepaintBoundary.
class GrainOverlay extends StatelessWidget {
  const GrainOverlay({super.key, this.opacity = 0.05});

  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _GrainPainter(context.colors.pearl.withValues(alpha: opacity)), size: Size.infinite),
        ),
      );
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final count = (size.width * size.height / 90).round().clamp(0, 12000);
    final points = Float32List(count * 2);
    for (var i = 0; i < count; i++) {
      points[i * 2] = rnd.nextDouble() * size.width;
      points[i * 2 + 1] = rnd.nextDouble() * size.height;
    }
    canvas.drawRawPoints(
      ui.PointMode.points,
      points,
      Paint()
        ..color = color
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GrainPainter old) => old.color != color;
}
