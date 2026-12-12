import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../data/content.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/photo.dart';
import '../sky/memory_detail_screen.dart';
import 'story_widgets.dart';

sealed class _Item {
  const _Item();
}

class _MonthItem extends _Item {
  const _MonthItem(this.month, this.headline, this.count);
  final int month;
  final String? headline;
  final int count;
}

class _MemoryItem extends _Item {
  const _MemoryItem(this.memory, this.alignLeft);
  final Memory memory;
  final bool alignLeft;
}

/// Chapter II: the year, told slowly.
class StoryScreen extends ConsumerWidget {
  const StoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final c = context.colors;

    final items = <_Item>[];
    var flip = false;
    for (final MapEntry(key: month, value: list) in content.byMonth.entries) {
      items.add(_MonthItem(month, content.monthHeadlines[month], list.length));
      for (final m in list) {
        items.add(_MemoryItem(m, flip = !flip));
      }
    }

    return ChapterScaffold(
      chapter: Chapter.story,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('2026', style: context.text.displayLarge?.copyWith(color: c.champagne))
                      .animate()
                      .fadeIn(duration: 1.seconds)
                      .slideY(begin: 0.25, curve: AppTheme.ease),
                  const SizedBox(height: 8),
                  Text('Our year, one month at a time.', style: context.text.headlineSmall)
                      .animate()
                      .fadeIn(delay: 300.ms, duration: 900.ms),
                  const SizedBox(height: 12),
                  Text('Scroll slowly. Some memories are hiding under gold.',
                          style: context.text.bodyMedium?.copyWith(color: c.mist))
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 900.ms),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => switch (items[i]) {
              _MonthItem item => _MonthHeader(item: item),
              _MemoryItem item => _StoryCard(item: item),
            },
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(32, 48, 32, 48),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  Text(
                    'Thank you for every\nsingle day of it.',
                    textAlign: TextAlign.center,
                    style: context.text.headlineMedium?.copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 32),
                  const NextChapterButton(chapter: Chapter.quiz),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.item});

  final _MonthItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 56, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.month.toString().padLeft(2, '0'),
                style: context.text.labelMedium?.copyWith(color: c.champagne),
              ),
              const SizedBox(width: 12),
              Expanded(child: Divider(color: c.champagne.withValues(alpha: 0.3), height: 9)),
            ],
          ),
          const SizedBox(height: 8),
          Text(monthName(item.month), style: context.text.displayMedium)
              .animate()
              .fadeIn(duration: AppTheme.slow)
              .slideX(begin: -0.06, curve: AppTheme.ease),
          if (item.headline != null) ...[
            const SizedBox(height: 8),
            Text(
              _stripMonthPrefix(item.headline!, item.month),
              style: context.text.bodyLarge?.copyWith(color: c.mist, fontStyle: FontStyle.italic),
            ).animate().fadeIn(delay: 200.ms, duration: AppTheme.slow),
          ],
        ],
      ),
    );
  }

  /// "March — the month…" reads better as just "the month…" under the title.
  static String _stripMonthPrefix(String headline, int month) {
    final prefix = '${monthName(month)} — ';
    return headline.startsWith(prefix) ? headline.substring(prefix.length) : headline;
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.item});

  final _MemoryItem item;

  @override
  Widget build(BuildContext context) {
    final m = item.memory;
    final c = context.colors;
    final angle = (item.alignLeft ? -1 : 1) * (0.015 + (m.index % 3) * 0.012);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Align(
        alignment: item.alignLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: 0.82,
          child: Column(
            crossAxisAlignment: item.alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Polaroid(
                asset: m.asset,
                caption: m.title,
                angle: angle,
                photo: ParallaxPhoto(asset: m.asset),
                child: m.scratch ? const ScratchFoil() : null,
              ).animate().fadeIn(duration: AppTheme.slow).slideY(begin: 0.08, curve: AppTheme.ease),
              if (m.caption.isNotEmpty) ...[
                const SizedBox(height: 20),
                TypewriterText(
                  m.caption,
                  delay: 400.ms,
                  textAlign: item.alignLeft ? TextAlign.start : TextAlign.end,
                  style: context.text.bodyLarge?.copyWith(color: c.pearl),
                ),
              ],
              if (m.place.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(m.place.toUpperCase(), style: context.text.labelSmall?.copyWith(color: c.champagne)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
