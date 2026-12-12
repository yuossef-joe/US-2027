import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/clock.dart';
import '../../core/music.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/photo.dart';

/// Chapter V: counting down to midnight, your photos drifting behind.
class CountdownScreen extends ConsumerStatefulWidget {
  const CountdownScreen({super.key});

  @override
  ConsumerState<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends ConsumerState<CountdownScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _drift =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  Timer? _timer;
  Duration _left = Duration.zero;
  bool _swelled = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _tick();
    // Compare against the clock every 200ms rather than counting ticks,
    // so it can never drift.
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(progressProvider.notifier).reach(Chapter.countdown);
      ref.read(musicProvider.notifier).start();
    });
  }

  void _tick() {
    final left = Moments.midnight.difference(ref.read(clockProvider).now());
    if (left.inSeconds != _left.inSeconds || left.isNegative) {
      final secs = left.inSeconds;
      if (secs <= 10 && secs > 0) HapticFeedback.heavyImpact();
      if (secs <= 60 && !_swelled) {
        _swelled = true;
        ref.read(musicProvider.notifier).swell();
      }
      if (mounted) setState(() => _left = left);
    }
    if (left <= Duration.zero && !_done) {
      _done = true;
      HapticFeedback.heavyImpact();
      ref.read(progressProvider.notifier).reach(Chapter.midnight);
      if (mounted) context.go(Chapter.midnight.route);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secs = math.max(0, _left.inSeconds);
    final finale = secs <= 10;
    final heroes = ref.watch(contentProvider).heroes(8);

    return ChapterScaffold(
      chapter: Chapter.countdown,
      showHeader: !finale,
      glow: finale ? 2.2 : 1.2,
      glowCenter: Alignment.center,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: _DriftingPhotos(drift: _drift, assets: [for (final m in heroes) m.asset])),
          Center(
            child: AnimatedSwitcher(
              duration: AppTheme.medium,
              child: finale ? _Finale(key: const ValueKey('finale'), seconds: secs) : _Clock(left: _left),
            ),
          ),
          if (!finale)
            Positioned(
              left: 24,
              right: 24,
              bottom: 32,
              child: _RotatingMemory(titles: [
                for (final m in ref.watch(contentProvider).memories)
                  if (m.title.isNotEmpty) m.title,
              ], seconds: secs),
            ),
        ],
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = left.isNegative ? Duration.zero : left;
    final days = d.inDays;
    final h = d.inHours % 24;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    final style = context.text.displayMedium?.copyWith(
      color: c.pearl,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    Widget unit(int value, String label) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RollingNumber(value: value, style: style),
            const SizedBox(height: 6),
            Text(label, style: context.text.labelSmall?.copyWith(color: c.mist)),
          ],
        );

    Widget colon() => Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Text(':', style: style?.copyWith(color: c.champagne)),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('UNTIL 2027', style: context.text.labelMedium?.copyWith(color: c.champagne)),
        const SizedBox(height: 20),
        FittedBox(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (days > 0) ...[unit(days, 'DAYS'), colon()],
              unit(h, 'HOURS'),
              colon(),
              unit(m, 'MINUTES'),
              colon(),
              unit(s, 'SECONDS'),
            ],
          ),
        ),
      ],
    );
  }
}

/// Two digits that roll upwards when they change.
class _RollingNumber extends StatelessWidget {
  const _RollingNumber({required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: AppTheme.ease,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) {
            final incoming = child.key == ValueKey(value);
            final offset = Tween(begin: Offset(0, incoming ? 0.6 : -0.6), end: Offset.zero).animate(animation);
            return FadeTransition(opacity: animation, child: SlideTransition(position: offset, child: child));
          },
          child: Text(value.toString().padLeft(2, '0'), key: ValueKey(value), style: style),
        ),
      );
}

/// The last ten seconds: one huge number that thumps like a heartbeat.
class _Finale extends StatelessWidget {
  const _Finale({super.key, required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      key: ValueKey(seconds),
      tween: Tween(begin: 1.5, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) => Opacity(
        opacity: ((scale - 1) * -1.6 + 1).clamp(0.2, 1),
        child: Transform.scale(scale: scale, child: child),
      ),
      child: Text(
        '$seconds',
        style: context.text.displayLarge?.copyWith(
          fontSize: 200,
          color: c.champagne,
          shadows: [Shadow(color: c.champagne.withValues(alpha: 0.6), blurRadius: 40)],
        ),
      ),
    );
  }
}

/// A gentle reminder of the year, changing every 8 seconds.
class _RotatingMemory extends StatelessWidget {
  const _RotatingMemory({required this.titles, required this.seconds});

  final List<String> titles;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    if (titles.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final title = titles[(seconds ~/ 8) % titles.length];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 900),
      child: Column(
        key: ValueKey(title),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('REMEMBER', style: context.text.labelSmall?.copyWith(color: c.mist)),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleLarge?.copyWith(fontStyle: FontStyle.italic, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

/// Polaroids floating slowly upwards in the background. Transform-only.
class _DriftingPhotos extends StatelessWidget {
  const _DriftingPhotos({required this.drift, required this.assets});

  final Animation<double> drift;
  final List<String> assets;

  @override
  Widget build(BuildContext context) {
    if (assets.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final rnd = math.Random(11);
        final specs = [
          for (var i = 0; i < assets.length; i++)
            (
              x: rnd.nextDouble() * (w - 110),
              phase: i / assets.length,
              angle: (rnd.nextDouble() - 0.5) * 0.3,
              scale: 0.75 + rnd.nextDouble() * 0.4,
            ),
        ];
        return Stack(
          children: [
            for (var i = 0; i < assets.length; i++)
              AnimatedBuilder(
                animation: drift,
                builder: (context, child) {
                  final t = (drift.value + specs[i].phase) % 1;
                  return Transform.translate(
                    offset: Offset(specs[i].x, h + 40 - t * (h + 240)),
                    child: child,
                  );
                },
                child: RepaintBoundary(
                  child: Opacity(
                    opacity: 0.22,
                    child: SizedBox(
                      width: 120 * specs[i].scale,
                      child: Polaroid(asset: assets[i], angle: specs[i].angle, decodeWidth: 320),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
