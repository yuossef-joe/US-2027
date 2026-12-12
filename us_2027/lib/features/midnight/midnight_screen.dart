import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/music.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import 'fireworks.dart';
import 'letter_view.dart';
import 'photo_atlas.dart';

/// Chapter VI: photo fireworks → a beating heart of photos → the letter.
class MidnightScreen extends ConsumerStatefulWidget {
  const MidnightScreen({super.key});

  @override
  ConsumerState<MidnightScreen> createState() => _MidnightScreenState();
}

enum _Stage { show, heart, letter }

class _MidnightScreenState extends ConsumerState<MidnightScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier<int>(0);
  FireworksEngine? _engine;
  Duration _last = Duration.zero;
  Size _size = Size.zero;
  _Stage _stage = _Stage.show;
  bool _letterOpen = false;
  bool _letterMounted = false;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    ref.listenManual(photoAtlasProvider, (_, next) => next.whenData(_start), fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(progressProvider.notifier)
        ..reach(Chapter.midnight)
        ..markMidnightSeen();
      ref.read(musicProvider.notifier).start();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _start(PhotoAtlas atlas) {
    if (_engine != null) return;
    _engine = FireworksEngine(atlas)..onBurst = HapticFeedback.lightImpact;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final engine = _engine;
    if (engine == null) return;
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 20);
    _last = elapsed;
    engine.update(dt, _size);
    _frame.value++;
    if (_stage == _Stage.show && engine.time >= FireworksEngine.heartFormed - 0.6) {
      HapticFeedback.mediumImpact();
      setState(() => _stage = _Stage.heart);
    }
  }

  void _replay() {
    HapticFeedback.lightImpact();
    _engine?.reset();
    setState(() {
      _stage = _Stage.show;
      _run++;
    });
  }

  void _openLetter() {
    HapticFeedback.mediumImpact();
    setState(() {
      _stage = _Stage.letter;
      _letterOpen = true;
      _letterMounted = true;
    });
    // The letter covers the sky: no need to keep simulating behind it.
    Future<void>.delayed(AppTheme.slow, () {
      if (mounted && _letterOpen) _ticker.muted = true;
    });
  }

  void _closeLetter() {
    _ticker.muted = false;
    setState(() {
      _letterOpen = false;
      _stage = _Stage.heart;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = ref.watch(contentProvider);
    final atlas = ref.watch(photoAtlasProvider);

    return ChapterScaffold(
      chapter: Chapter.midnight,
      showHeader: false,
      backToPrevious: false,
      glow: 0.6,
      body: Stack(
        fit: StackFit.expand,
        children: [
          atlas.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Center(
              child: Text('Couldn’t load the photos for the fireworks.\n$e',
                  textAlign: TextAlign.center, style: context.text.bodyMedium?.copyWith(color: c.mist)),
            ),
            data: (_) {
              if (_engine == null) return const SizedBox.shrink();
              return LayoutBuilder(builder: (context, constraints) {
                _size = constraints.biggest;
                return RepaintBoundary(
                  child: CustomPaint(
                    size: _size,
                    painter: FireworksPainter(engine: _engine!, frame: _frame, glow: c.champagne, trail: c.pearl),
                  ),
                );
              });
            },
          ),

          // "2027" rises in during the show.
          Align(
            alignment: const Alignment(0, -0.92),
            child: IgnorePointer(
              child: Text(
                '2027',
                style: context.text.displayMedium?.copyWith(
                  color: c.champagne,
                  letterSpacing: 6,
                  shadows: [Shadow(color: c.champagne.withValues(alpha: 0.7), blurRadius: 30)],
                ),
              )
                  .animate(key: ValueKey(_run))
                  .fadeIn(delay: 1500.ms, duration: 1200.ms)
                  .slideY(begin: 0.4, curve: AppTheme.ease, duration: 1200.ms),
            ),
          ),

          if (_stage == _Stage.heart)
            Align(
              alignment: const Alignment(0, 0.72),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Happy New Year,\n${content.herName}.',
                      textAlign: TextAlign.center,
                      style: context.text.headlineLarge?.copyWith(fontStyle: FontStyle.italic),
                    ).animate().fadeIn(duration: 1.seconds).slideY(begin: 0.3, curve: AppTheme.ease),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: _openLetter,
                      icon: const Icon(Icons.mail_outline_rounded),
                      label: const Text('Open your letter'),
                    ).animate().fadeIn(delay: 1200.ms, duration: AppTheme.slow),
                    const SizedBox(height: 8),
                    TextButton(onPressed: _replay, child: const Text('Replay the fireworks'))
                        .animate()
                        .fadeIn(delay: 1800.ms, duration: AppTheme.slow),
                  ],
                ),
              ),
            ),

          // The letter slides up over everything.
          IgnorePointer(
            ignoring: !_letterOpen,
            child: AnimatedSlide(
              offset: _letterOpen ? Offset.zero : const Offset(0, 1.05),
              duration: AppTheme.slow,
              curve: AppTheme.ease,
              child: _letterMounted
                  ? LetterView(
                      letter: content.letter,
                      signature: content.signature,
                      name: content.hisName,
                      onClose: _closeLetter,
                      onContinue: () {
                        ref.read(progressProvider.notifier).reach(Chapter.keepsake);
                        context.go(Chapter.keepsake.route);
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
