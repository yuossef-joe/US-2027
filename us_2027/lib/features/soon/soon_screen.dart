import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/clock.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/heart.dart';

/// Shown when she reaches the countdown before New Year's Eve.
class SoonScreen extends ConsumerStatefulWidget {
  const SoonScreen({super.key});

  @override
  ConsumerState<SoonScreen> createState() => _SoonScreenState();
}

class _SoonScreenState extends ConsumerState<SoonScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // If she leaves the app open into Dec 31, move straight to the countdown.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (ref.read(clockProvider).phase != Phase.teaser && mounted) {
        context.go(Chapter.countdown.route);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    final days = Moments.eve.difference(today).inDays;
    final c = context.colors;

    return ChapterScaffold(
      chapter: Chapter.countdown,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlowHeart(size: 64, color: c.rose)
                  .animate(onPlay: (a) => a.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.08, duration: 1400.ms, curve: Curves.easeInOut),
              const SizedBox(height: 32),
              Text('Not yet, my love.', textAlign: TextAlign.center, style: context.text.displaySmall),
              const SizedBox(height: 16),
              Text(
                'The last two chapters open on New Year’s Eve.',
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(color: c.mist),
              ),
              const SizedBox(height: 40),
              Text(
                '$days',
                style: context.text.displayLarge?.copyWith(
                  color: c.champagne,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ).animate().fadeIn(duration: AppTheme.slow).scaleXY(begin: 0.8, curve: Curves.easeOutBack),
              Text(days == 1 ? 'DAY TO GO' : 'DAYS TO GO', style: context.text.labelMedium?.copyWith(color: c.champagne)),
              const SizedBox(height: 48),
              OutlinedButton.icon(
                onPressed: () => context.go(Chapter.sky.route),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Revisit our sky'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
