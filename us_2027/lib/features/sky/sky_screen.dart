import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../data/content.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/photo.dart';

/// Chapter I: every star in the sky is one of your photos.
class SkyScreen extends ConsumerStatefulWidget {
  const SkyScreen({super.key});

  @override
  ConsumerState<SkyScreen> createState() => _SkyScreenState();
}

class _SkyScreenState extends ConsumerState<SkyScreen> with TickerProviderStateMixin {
  /// One shared clock for every twinkle on screen.
  late final AnimationController _twinkle =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  /// Draws the constellation lines in on arrival.
  late final AnimationController _draw =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();

  @override
  void dispose() {
    _twinkle.dispose();
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memories = ref.watch(contentProvider).memories;
    final c = context.colors;

    return ChapterScaffold(
      chapter: Chapter.sky,
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _StarFieldPainter(_twinkle, c.pearl, c.champagne)),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final layout = _SkyLayout.compute(memories, constraints.maxWidth);
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Every star is\na moment with you.', style: context.text.displaySmall)
                              .animate()
                              .fadeIn(duration: 900.ms)
                              .slideY(begin: 0.2, curve: AppTheme.ease),
                          const SizedBox(height: 12),
                          Text(
                            'Tap one to remember it.',
                            style: context.text.bodyLarge?.copyWith(color: c.mist),
                          ).animate().fadeIn(duration: 900.ms, delay: 300.ms),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: layout.height,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _ConstellationPainter(layout, _draw, c.champagne),
                              ),
                            ),
                          ),
                          for (final m in memories)
                            Positioned(
                              left: layout.centers[m.index].dx - layout.sizeOf(m) / 2,
                              top: layout.centers[m.index].dy - layout.sizeOf(m) / 2,
                              child: _PhotoStar(
                                memory: m,
                                size: layout.sizeOf(m),
                                twinkle: _Twinkle(_twinkle, phase: (m.index * 0.137) % 1),
                              )
                                  .animate()
                                  .fadeIn(delay: (400 + m.index * 45).ms, duration: 700.ms)
                                  .scaleXY(begin: 0.2, curve: Curves.easeOutBack, duration: 700.ms),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                      child: Center(child: NextChapterButton(chapter: Chapter.story)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Places stars on a jittered grid that snakes row by row, so date order
/// reads as a path through the sky and stars never overlap.
class _SkyLayout {
  _SkyLayout(this.centers, this.height, this.monthOf);

  static const columns = 3;
  static const rowHeight = 128.0;

  final List<Offset> centers;
  final double height;
  final List<int> monthOf;

  double sizeOf(Memory m) => m.hero ? 78 : 60;

  static _SkyLayout compute(List<Memory> memories, double width) {
    final rnd = math.Random(2027);
    final cell = width / columns;
    final centers = <Offset>[];
    for (var i = 0; i < memories.length; i++) {
      final row = i ~/ columns;
      final col = row.isEven ? i % columns : columns - 1 - i % columns;
      centers.add(Offset(
        cell * (col + 0.5) + (rnd.nextDouble() - 0.5) * cell * 0.45,
        rowHeight * (row + 0.5) + (rnd.nextDouble() - 0.5) * rowHeight * 0.35,
      ));
    }
    final rows = (memories.length / columns).ceil();
    return _SkyLayout(centers, rows * rowHeight + 24, [for (final m in memories) m.date.month]);
  }
}

class _PhotoStar extends StatelessWidget {
  const _PhotoStar({required this.memory, required this.size, required this.twinkle});

  final Memory memory;
  final double size;
  final Animation<double> twinkle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: memory.title.isEmpty ? 'Memory ${memory.index + 1}' : memory.title,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          context.push(Routes.memoryAt(memory.index));
        },
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Glow breathes on its own phase; opacity only, so it's cheap.
              Positioned.fill(
                child: FadeTransition(
                  opacity: twinkle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: c.champagne.withValues(alpha: 0.55), blurRadius: size * 0.45),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.champagne, width: 1.6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Hero(
                      tag: memory.heroTag,
                      flightShuttleBuilder: memoryFlightShuttle,
                      child: ClipOval(child: Photo(memory.asset, decodeWidth: 240)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Morphs the circle thumbnail into the rectangular polaroid photo.
Widget memoryFlightShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromContext,
  BuildContext toContext,
) {
  final hero = (direction == HeroFlightDirection.push ? toContext.widget : fromContext.widget) as Hero;
  final asset = _assetOf(hero.child);
  final curved = CurvedAnimation(parent: animation, curve: AppTheme.ease);
  return AnimatedBuilder(
    animation: curved,
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) {
        final circle = constraints.biggest.shortestSide / 2;
        return ClipRRect(
          borderRadius: BorderRadius.circular(ui.lerpDouble(circle, 2, curved.value)!),
          child: asset == null ? hero.child : Photo(asset, decodeWidth: 900),
        );
      },
    ),
  );
}

String? _assetOf(Widget w) {
  if (w is Photo) return w.asset;
  if (w is ClipOval) return w.child == null ? null : _assetOf(w.child!);
  if (w is ClipRRect) return w.child == null ? null : _assetOf(w.child!);
  if (w is AspectRatio) return w.child == null ? null : _assetOf(w.child!);
  return null;
}

/// A phase-shifted view of the shared twinkle clock, mapped to 0.35..1.
class _Twinkle extends Animation<double> with AnimationWithParentMixin<double> {
  _Twinkle(this.parent, {required this.phase});

  @override
  final Animation<double> parent;
  final double phase;

  @override
  double get value => 0.675 + 0.325 * math.sin(2 * math.pi * (parent.value + phase));
}

class _StarFieldPainter extends CustomPainter {
  _StarFieldPainter(this.twinkle, this.color, this.warm) : super(repaint: twinkle);

  final Animation<double> twinkle;
  final Color color;
  final Color warm;

  static final _stars = () {
    final rnd = math.Random(31);
    // x, y (0..1), radius, phase, speed (whole number so the loop is seamless)
    return List.generate(170, (_) => [
          rnd.nextDouble(),
          rnd.nextDouble(),
          0.4 + rnd.nextDouble() * 1.2,
          rnd.nextDouble(),
          (1 + rnd.nextInt(3)).toDouble(),
        ]);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = twinkle.value;
    final paint = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final a = 0.25 + 0.6 * (0.5 + 0.5 * math.sin(2 * math.pi * (t * s[4] + s[3])));
      paint.color = (i % 7 == 0 ? warm : color).withValues(alpha: a);
      canvas.drawCircle(Offset(s[0] * size.width, s[1] * size.height), s[2], paint);
    }
  }

  @override
  bool shouldRepaint(_StarFieldPainter old) => old.color != color || old.warm != warm;
}

/// Thin lines joining photos taken in the same month.
class _ConstellationPainter extends CustomPainter {
  _ConstellationPainter(this.layout, this.progress, this.color) : super(repaint: progress);

  final _SkyLayout layout;
  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final segments = <(Offset, Offset)>[];
    for (var i = 1; i < layout.centers.length; i++) {
      if (layout.monthOf[i] == layout.monthOf[i - 1]) {
        segments.add((layout.centers[i - 1], layout.centers[i]));
      }
    }
    if (segments.isEmpty) return;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.32)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    final t = Curves.easeInOut.transform(progress.value) * segments.length;
    for (var i = 0; i < segments.length; i++) {
      final local = (t - i).clamp(0.0, 1.0);
      if (local <= 0) break;
      final (a, b) = segments[i];
      canvas.drawLine(a, Offset.lerp(a, b, local)!, paint);
    }

    final dots = Float32List.fromList([for (final c in layout.centers) ...[c.dx, c.dy]]);
    canvas.drawRawPoints(ui.PointMode.points, dots, paint..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) => old.layout != layout || old.color != color;
}
