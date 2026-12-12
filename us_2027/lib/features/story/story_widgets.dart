import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../shared/widgets/photo.dart';

/// A photo that drifts slower than the page as it scrolls, inside its frame.
class ParallaxPhoto extends StatefulWidget {
  const ParallaxPhoto({super.key, required this.asset});

  final String asset;

  @override
  State<ParallaxPhoto> createState() => _ParallaxPhotoState();
}

class _ParallaxPhotoState extends State<ParallaxPhoto> {
  final _photoKey = GlobalKey();

  @override
  Widget build(BuildContext context) => Flow(
        delegate: _ParallaxDelegate(
          scrollable: Scrollable.of(context),
          itemContext: context,
          photoKey: _photoKey,
        ),
        children: [Photo(widget.asset, key: _photoKey, decodeWidth: 1000)],
      );
}

class _ParallaxDelegate extends FlowDelegate {
  _ParallaxDelegate({required this.scrollable, required this.itemContext, required this.photoKey})
      : super(repaint: scrollable.position);

  static const overscan = 1.28;

  final ScrollableState scrollable;
  final BuildContext itemContext;
  final GlobalKey photoKey;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth, height: constraints.maxHeight * overscan);

  @override
  void paintChildren(FlowPaintingContext context) {
    final viewport = scrollable.context.findRenderObject() as RenderBox?;
    final item = itemContext.findRenderObject() as RenderBox?;
    if (viewport == null || item == null || !item.attached) {
      context.paintChild(0);
      return;
    }
    final centre = item.localToGlobal(item.size.center(Offset.zero), ancestor: viewport);
    final fraction = (centre.dy / viewport.size.height).clamp(0.0, 1.0);
    final extra = context.size.height * (overscan - 1);
    context.paintChild(0, transform: Matrix4.translationValues(0, -extra * fraction, 0));
  }

  @override
  bool shouldRepaint(_ParallaxDelegate old) =>
      scrollable != old.scrollable || itemContext != old.itemContext || photoKey != old.photoKey;
}

/// Text that types itself out once, when first built.
class TypewriterText extends StatefulWidget {
  const TypewriterText(this.text, {super.key, this.style, this.textAlign = TextAlign.start, this.delay = Duration.zero});

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final Duration delay;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.text.length * 32).clamp(300, 6000)),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final shown = (widget.text.length * _controller.value).round();
        // The hidden part keeps its space, so the layout never jumps.
        return Text.rich(
          TextSpan(children: [
            TextSpan(text: widget.text.substring(0, shown)),
            TextSpan(
              text: widget.text.substring(shown),
              style: TextStyle(color: style.color?.withValues(alpha: 0)),
            ),
          ]),
          style: style,
          textAlign: widget.textAlign,
        );
      },
    );
  }
}

/// Gold foil over a photo; scratch it away to reveal what's underneath.
class ScratchFoil extends StatefulWidget {
  const ScratchFoil({super.key, this.label = 'Guess where this was?', this.onRevealed});

  final String label;
  final VoidCallback? onRevealed;

  @override
  State<ScratchFoil> createState() => _ScratchFoilState();
}

class _ScratchFoilState extends State<ScratchFoil> {
  static const _grid = 14;
  static const _brush = 46.0;
  static const _revealAt = 0.55;

  final _strokes = <List<Offset>>[];
  final _cleared = <int>{};
  final _repaint = ValueNotifier<int>(0);
  bool _revealed = false;
  bool _gone = false;

  @override
  void dispose() {
    _repaint.dispose();
    super.dispose();
  }

  void _scratch(Offset p, Size size, {bool start = false}) {
    if (_revealed) return;
    if (start || _strokes.isEmpty) _strokes.add([]);
    _strokes.last.add(p);

    final r = _brush / 2;
    final cw = size.width / _grid;
    final ch = size.height / _grid;
    for (var gx = ((p.dx - r) / cw).floor(); gx <= ((p.dx + r) / cw).floor(); gx++) {
      for (var gy = ((p.dy - r) / ch).floor(); gy <= ((p.dy + r) / ch).floor(); gy++) {
        if (gx >= 0 && gy >= 0 && gx < _grid && gy < _grid) _cleared.add(gy * _grid + gx);
      }
    }
    _repaint.value++;
    if (_strokes.last.length % 6 == 0) HapticFeedback.selectionClick();

    if (_cleared.length / (_grid * _grid) >= _revealAt) {
      HapticFeedback.mediumImpact();
      setState(() => _revealed = true);
      widget.onRevealed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return AnimatedOpacity(
          opacity: _revealed ? 0 : 1,
          duration: AppTheme.slow,
          curve: Curves.easeOut,
          onEnd: () => setState(() => _gone = true),
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _EagerPanRecognizer: GestureRecognizerFactoryWithHandlers<_EagerPanRecognizer>(
                _EagerPanRecognizer.new,
                (r) => r
                  ..onStart = ((d) => _scratch(d.localPosition, size, start: true))
                  ..onUpdate = ((d) => _scratch(d.localPosition, size)),
              ),
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _FoilPainter(
                  strokes: _strokes,
                  repaint: _repaint,
                  brush: _brush,
                  gold: c.champagne,
                  ink: c.midnight,
                  label: widget.label,
                  labelStyle: context.text.titleLarge!.copyWith(color: c.midnight, fontStyle: FontStyle.italic),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Wins the gesture arena immediately, so scratching never scrolls the page.
class _EagerPanRecognizer extends PanGestureRecognizer {
  _EagerPanRecognizer() : super(supportedDevices: null);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _FoilPainter extends CustomPainter {
  _FoilPainter({
    required this.strokes,
    required Listenable repaint,
    required this.brush,
    required this.gold,
    required this.ink,
    required this.label,
    required this.labelStyle,
  }) : super(repaint: repaint);

  final List<List<Offset>> strokes;
  final double brush;
  final Color gold;
  final Color ink;
  final String label;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());

    // Brushed-gold foil.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(gold, const Color(0xFFFFFFFF), 0.35)!,
            gold,
            Color.lerp(gold, ink, 0.25)!,
            Color.lerp(gold, const Color(0xFFFFFFFF), 0.25)!,
          ],
          stops: const [0, 0.4, 0.7, 1],
        ).createShader(rect),
    );
    final sheen = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + size.width * 0.08), sheen);
    }
    final sparkle = math.Random(5);
    final dot = Paint()..color = const Color(0x66FFFFFF);
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
        Offset(sparkle.nextDouble() * size.width, sparkle.nextDouble() * size.height),
        0.6 + sparkle.nextDouble() * 1.2,
        dot,
      );
    }

    final tp = TextPainter(
      text: TextSpan(text: '✦\n$label\n', style: labelStyle, children: [
        TextSpan(text: 'scratch me', style: labelStyle.copyWith(fontSize: 13, fontStyle: FontStyle.normal, letterSpacing: 2)),
      ]),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 32);
    tp.paint(canvas, Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));

    // Erase where she has scratched.
    final eraser = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = brush
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, brush / 2, eraser..style = PaintingStyle.fill);
        eraser.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final p in stroke.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, eraser);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoilPainter old) => true;
}
