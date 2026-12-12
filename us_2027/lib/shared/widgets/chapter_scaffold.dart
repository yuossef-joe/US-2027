import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/clock.dart';
import '../../core/music.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import 'atmosphere.dart';

/// Shared frame for every chapter: atmosphere, header, chapter menu, and
/// Android back = previous chapter (instead of closing the app).
class ChapterScaffold extends StatelessWidget {
  const ChapterScaffold({
    super.key,
    required this.chapter,
    required this.body,
    this.showHeader = true,
    this.glow = 1,
    this.glowCenter = const Alignment(0, -0.85),
    this.backToPrevious = true,
  });

  final Chapter chapter;
  final Widget body;
  final bool showHeader;
  final double glow;
  final Alignment glowCenter;

  /// When false, the system back gesture is swallowed (used during midnight).
  final bool backToPrevious;

  @override
  Widget build(BuildContext context) {
    final previous = chapter.previous;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !backToPrevious) return;
        if (previous == null) {
          SystemNavigator.pop();
        } else {
          context.go(previous.route);
        }
      },
      child: Scaffold(
        body: Atmosphere(
          glow: glow,
          glowCenter: glowCenter,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHeader) ChapterHeader(chapter: chapter),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChapterHeader extends StatelessWidget {
  const ChapterHeader({super.key, required this.chapter});

  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'CHAPTER ${chapter.numeral}  ·  ${chapter.title.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(color: c.champagne),
            ),
          ),
          const MuteButton(),
          IconButton(
            tooltip: 'Chapters',
            onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => const ChaptersSheet()),
            icon: Icon(Icons.auto_awesome_motion_outlined, color: c.pearl),
          ),
        ],
      ),
    );
  }
}

class MuteButton extends ConsumerWidget {
  const MuteButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final music = ref.watch(musicProvider);
    if (!music.available) return const SizedBox.shrink();
    return IconButton(
      tooltip: music.muted ? 'Play music' : 'Mute music',
      onPressed: () => ref.read(musicProvider.notifier).toggleMute(),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Icon(
          music.muted ? Icons.music_off_outlined : Icons.music_note_outlined,
          key: ValueKey(music.muted),
          color: context.colors.pearl,
        ),
      ),
    );
  }
}

/// Jump back to any chapter she has already opened.
class ChaptersSheet extends ConsumerWidget {
  const ChaptersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reached = ref.watch(progressProvider.select((p) => p.reached));
    final phase = ref.watch(clockProvider).phase;
    final c = context.colors;
    final current = GoRouterState.of(context).matchedLocation;

    bool timeLocked(Chapter ch) => switch (ch) {
          Chapter.countdown => phase == Phase.teaser,
          Chapter.midnight || Chapter.keepsake => phase != Phase.newYear,
          _ => false,
        };

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Our story', style: context.text.headlineSmall),
          ),
          for (final ch in Chapter.values)
            Builder(builder: (context) {
              final open = ch.index <= reached.index && !timeLocked(ch);
              final here = current == ch.route;
              return ListTile(
                enabled: open,
                minTileHeight: 56,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                selected: here,
                selectedTileColor: c.champagne.withValues(alpha: 0.08),
                leading: SizedBox(
                  width: 32,
                  child: Text(ch.numeral, style: context.text.titleLarge?.copyWith(color: c.champagne)),
                ),
                title: Text(ch.title, style: context.text.bodyLarge?.copyWith(color: open ? c.pearl : c.mist)),
                trailing: open ? null : Icon(Icons.lock_outline, size: 18, color: c.mist),
                onTap: () {
                  Navigator.of(context).pop();
                  if (!here) context.go(ch.route);
                },
              );
            }),
        ],
      ),
    );
  }
}

/// Records progress, then moves on to [chapter].
class NextChapterButton extends ConsumerWidget {
  const NextChapterButton({super.key, required this.chapter, this.label});

  final Chapter chapter;
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton.icon(
        onPressed: () {
          HapticFeedback.lightImpact();
          final content = ref.read(contentProvider);
          if (chapter == Chapter.countdown && content.midnightMode == MidnightMode.afterChapters) {
            // Story mode: the chapters are done, so midnight is on its way.
            ref.read(clockProvider).scheduleMidnightIn(Duration(seconds: content.countdownSeconds));
          }
          ref.read(progressProvider.notifier).reach(chapter);
          context.go(chapter.route);
        },
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.arrow_forward_rounded),
        label: Text(label ?? 'Chapter ${chapter.numeral}: ${chapter.title}'),
      );
}
