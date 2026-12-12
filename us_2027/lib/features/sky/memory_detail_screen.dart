import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../data/content.dart';
import '../../shared/widgets/photo.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String formatDay(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String monthName(int month) => _months[month - 1];

/// A star, opened: the full polaroid. Swipe for the neighbours.
class MemoryDetailScreen extends ConsumerStatefulWidget {
  const MemoryDetailScreen({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  ConsumerState<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  late final PageController _pages = PageController(initialPage: widget.initialIndex, viewportFraction: 0.86);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memories = ref.watch(contentProvider).memories;
    final c = context.colors;

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => context.pop(),
                icon: Icon(Icons.close_rounded, color: c.pearl),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: memories.length,
                onPageChanged: (_) => HapticFeedback.selectionClick(),
                itemBuilder: (context, i) => _MemoryPage(memory: memories[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'swipe for more  ·  tap outside to close',
                style: context.text.labelSmall?.copyWith(color: c.mist),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemoryPage extends StatelessWidget {
  const _MemoryPage({required this.memory});

  final Memory memory;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final angle = ((memory.index * 37) % 7 - 3) / 100; // a gentle, stable tilt
    final meta = [formatDay(memory.date), if (memory.place.isNotEmpty) memory.place].join('  ·  ');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Polaroid(
                asset: memory.asset,
                caption: memory.title,
                angle: angle,
                heroTag: memory.heroTag,
              ),
            ),
            const SizedBox(height: 28),
            Text(meta.toUpperCase(), style: context.text.labelMedium?.copyWith(color: c.champagne))
                .animate()
                .fadeIn(delay: 350.ms, duration: AppTheme.slow),
            if (memory.caption.isNotEmpty) ...[
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(
                  memory.caption,
                  textAlign: TextAlign.center,
                  style: context.text.headlineSmall?.copyWith(fontStyle: FontStyle.italic),
                ),
              ).animate().fadeIn(delay: 500.ms, duration: AppTheme.slow).slideY(begin: 0.2, curve: AppTheme.ease),
            ],
          ],
        ),
      ),
    );
  }
}
