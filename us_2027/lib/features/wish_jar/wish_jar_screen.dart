import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/clock.dart';
import '../../data/content.dart';
import '../../data/wishes.dart';
import '../../shared/widgets/chapter_scaffold.dart';

/// Chapter IV: wishes folded into paper stars, sealed until 1 Jan 2028.
class WishJarScreen extends ConsumerStatefulWidget {
  const WishJarScreen({super.key});

  @override
  ConsumerState<WishJarScreen> createState() => _WishJarScreenState();
}

class _WishJarScreenState extends ConsumerState<WishJarScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..value = 1;
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _fall.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _drop() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _focus.unfocus();
    HapticFeedback.mediumImpact();
    await ref.read(wishesProvider.notifier).add(text);
    _input.clear();
    await _fall.forward(from: 0);
    HapticFeedback.lightImpact();
  }

  void _openStar(Wish wish) {
    HapticFeedback.selectionClick();
    final opened = !ref.read(clockProvider).now().isBefore(Moments.capsuleOpens);
    final c = context.colors;
    if (!opened) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
            '${wish.fromHer ? 'Your' : 'His'} wish is sealed until 1 January 2028 ✦',
            style: context.text.bodyMedium?.copyWith(color: c.pearl),
          ),
        ));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 8, 32, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(wish.fromHer ? 'YOUR WISH' : 'HIS WISH', style: context.text.labelMedium?.copyWith(color: c.champagne)),
            const SizedBox(height: 16),
            Text(wish.text, textAlign: TextAlign.center, style: context.text.headlineMedium?.copyWith(fontStyle: FontStyle.italic)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wishes = ref.watch(wishesProvider);
    final content = ref.watch(contentProvider);
    final hers = wishes.where((w) => w.fromHer).length;
    final left = WishesNotifier.maxHers - hers;
    final c = context.colors;

    return ChapterScaffold(
      chapter: Chapter.wishes,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          Text('Make a wish\nfor 2027.', style: context.text.displaySmall)
              .animate()
              .fadeIn(duration: 900.ms)
              .slideY(begin: 0.2, curve: AppTheme.ease),
          const SizedBox(height: 12),
          Text(
            '${content.hisName == 'Me' ? 'My' : '${content.hisName}’s'} ${content.hisWishes.length} wishes are already inside. '
            'Add up to ${WishesNotifier.maxHers} of yours. We open the jar together on New Year’s Day 2028.',
            style: context.text.bodyLarge?.copyWith(color: c.mist),
          ).animate().fadeIn(delay: 300.ms, duration: 900.ms),
          const SizedBox(height: 16),
          SizedBox(
            height: 320,
            child: _Jar(wishes: wishes, fall: _fall, onTapWish: _openStar),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'SEALED UNTIL 1 · 1 · 2028',
              style: context.text.labelMedium?.copyWith(color: c.champagne),
            ),
          ),
          const SizedBox(height: 24),
          if (left > 0) ...[
            TextField(
              controller: _input,
              focusNode: _focus,
              maxLength: 120,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: context.text.bodyLarge,
              decoration: InputDecoration(
                hintText: 'A wish for us in 2027…',
                counterStyle: context.text.labelSmall?.copyWith(color: c.mist),
              ),
              onSubmitted: (_) => _drop(),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _input,
              builder: (context, value, _) => FilledButton.icon(
                onPressed: value.text.trim().isEmpty ? null : _drop,
                icon: const Icon(Icons.auto_awesome),
                label: Text('Fold & drop it in  ($left left)'),
              ),
            ),
          ] else
            Text(
              'All your wishes are inside. ♡',
              textAlign: TextAlign.center,
              style: context.text.headlineSmall?.copyWith(fontStyle: FontStyle.italic),
            ).animate().fadeIn(),
          const SizedBox(height: 32),
          if (hers > 0)
            Center(child: const NextChapterButton(chapter: Chapter.countdown).animate().fadeIn(duration: AppTheme.slow)),
        ],
      ),
    );
  }
}

class _Jar extends StatelessWidget {
  const _Jar({required this.wishes, required this.fall, required this.onTapWish});

  final List<Wish> wishes;
  final Animation<double> fall;
  final ValueChanged<Wish> onTapWish;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final geometry = _JarGeometry(size);
        return GestureDetector(
          onTapUp: (d) {
            for (var i = wishes.length - 1; i >= 0; i--) {
              if ((geometry.slot(i).$1 - d.localPosition).distance < 26) {
                onTapWish(wishes[i]);
                return;
              }
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _JarPainter(
                geometry: geometry,
                wishes: wishes,
                fall: fall,
                glass: c.pearl,
                lid: c.champagne,
                hisColor: c.champagne,
                herColor: c.rose,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _JarGeometry {
  _JarGeometry(this.size)
      : body = Rect.fromLTRB(size.width * 0.5 - 115, size.height * 0.2, size.width * 0.5 + 115, size.height - 6),
        neck = Rect.fromLTRB(size.width * 0.5 - 72, size.height * 0.1, size.width * 0.5 + 72, size.height * 0.2 + 2),
        lid = Rect.fromLTRB(size.width * 0.5 - 82, size.height * 0.02, size.width * 0.5 + 82, size.height * 0.1);

  final Size size;
  final Rect body;
  final Rect neck;
  final Rect lid;

  /// Resting place and tilt of the i-th star, piling up from the bottom.
  (Offset, double) slot(int i) {
    const perRow = 5;
    final rnd = math.Random(i * 7919 + 13);
    final row = i ~/ perRow;
    final col = i % perRow;
    final inner = body.deflate(26);
    final step = inner.width / (perRow - 0.5);
    final x = inner.left + step * (col + (row.isOdd ? 0.5 : 0.1)) + (rnd.nextDouble() - 0.5) * 10;
    final y = inner.bottom - row * 30 - rnd.nextDouble() * 8;
    return (Offset(x.clamp(inner.left, inner.right), y), rnd.nextDouble() * math.pi);
  }
}

class _JarPainter extends CustomPainter {
  _JarPainter({
    required this.geometry,
    required this.wishes,
    required this.fall,
    required this.glass,
    required this.lid,
    required this.hisColor,
    required this.herColor,
  }) : super(repaint: fall);

  final _JarGeometry geometry;
  final List<Wish> wishes;
  final Animation<double> fall;
  final Color glass;
  final Color lid;
  final Color hisColor;
  final Color herColor;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final jar = Path()
      ..addRRect(RRect.fromRectAndRadius(g.body, const Radius.circular(42)))
      ..addRRect(RRect.fromRectAndRadius(g.neck, const Radius.circular(10)));

    canvas.drawPath(
      jar,
      Paint()
        ..shader = LinearGradient(
          colors: [glass.withValues(alpha: 0.10), glass.withValues(alpha: 0.03), glass.withValues(alpha: 0.08)],
        ).createShader(g.body),
    );

    // Stars: all resting, except the newest which may be falling in.
    for (var i = 0; i < wishes.length; i++) {
      final (rest, tilt) = g.slot(i);
      var pos = rest;
      var angle = tilt;
      if (i == wishes.length - 1 && fall.value < 1) {
        final t = Curves.bounceOut.transform(fall.value);
        pos = Offset.lerp(Offset(g.neck.center.dx, g.lid.top - 30), rest, t)!;
        angle = tilt + (1 - t) * math.pi * 3;
      }
      _star(canvas, pos, angle, wishes[i].fromHer ? herColor : hisColor);
    }

    canvas.drawPath(
      jar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = glass.withValues(alpha: 0.35),
    );
    // Glass shine.
    canvas.drawArc(
      g.body.deflate(14),
      math.pi * 0.9,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = glass.withValues(alpha: 0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(g.lid, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(lid, glass, 0.4)!, lid],
        ).createShader(g.lid),
    );
  }

  void _star(Canvas canvas, Offset c, double angle, Color color) {
    const outer = 13.0;
    const inner = 6.0;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = angle + i * math.pi / 5 - math.pi / 2;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = glass.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_JarPainter old) => old.wishes != wishes || old.geometry.size != geometry.size;
}
