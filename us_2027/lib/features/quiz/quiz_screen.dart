import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/photo.dart';

/// Chapter III: a playful quiz. Every answer reveals a hidden photo.
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _current = 0;
  int? _picked;
  int _score = 0;

  bool get _answered => _picked != null;

  void _pick(QuizQuestion q, int option) {
    if (_answered) return;
    final right = option == q.answer;
    right ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
    setState(() {
      _picked = option;
      if (right) _score++;
    });
  }

  void _next(int total) {
    HapticFeedback.lightImpact();
    setState(() {
      _current++;
      _picked = null;
    });
    if (_current >= total) ref.read(progressProvider.notifier).saveQuizScore(_score);
  }

  @override
  Widget build(BuildContext context) {
    final quiz = ref.watch(contentProvider).quiz;
    final done = _current >= quiz.length;

    return ChapterScaffold(
      chapter: Chapter.quiz,
      body: AnimatedSwitcher(
        duration: AppTheme.slow,
        switchInCurve: AppTheme.ease,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: done
            ? _Result(key: const ValueKey('result'), score: _score, total: quiz.length)
            : _QuestionView(
                key: ValueKey(_current),
                number: _current + 1,
                total: quiz.length,
                question: quiz[_current],
                picked: _picked,
                onPick: (i) => _pick(quiz[_current], i),
                onNext: () => _next(quiz.length),
              ),
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    super.key,
    required this.number,
    required this.total,
    required this.question,
    required this.picked,
    required this.onPick,
    required this.onNext,
  });

  final int number;
  final int total;
  final QuizQuestion question;
  final int? picked;
  final ValueChanged<int> onPick;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final answered = picked != null;
    final right = picked == question.answer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        Text('QUESTION $number OF $total', style: context.text.labelMedium?.copyWith(color: c.mist)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: number / total),
            duration: AppTheme.slow,
            curve: AppTheme.ease,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 3,
              color: c.champagne,
              backgroundColor: c.ink,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(question.question, style: context.text.headlineLarge),
        const SizedBox(height: 28),
        for (var i = 0; i < question.options.length; i++) ...[
          _OptionTile(
            label: question.options[i],
            state: !answered
                ? _OptionState.idle
                : i == question.answer
                    ? _OptionState.right
                    : i == picked
                        ? _OptionState.wrong
                        : _OptionState.faded,
            onTap: () => onPick(i),
          ),
          const SizedBox(height: 12),
        ],
        if (answered) ...[
          const SizedBox(height: 12),
          Text(
            right ? 'Correct ♡' : 'Close… it was “${question.options[question.answer]}”',
            textAlign: TextAlign.center,
            style: context.text.headlineSmall?.copyWith(color: right ? c.champagne : c.rose, fontStyle: FontStyle.italic),
          ).animate().fadeIn(duration: AppTheme.medium),
          if (question.rewardAsset != null) ...[
            const SizedBox(height: 20),
            Center(
              child: SizedBox(
                width: 240,
                child: Polaroid(asset: question.rewardAsset!, angle: right ? -0.04 : 0.04, decodeWidth: 700),
              ),
            )
                .animate()
                .fadeIn(duration: AppTheme.slow)
                .slideY(begin: 0.3, curve: Curves.easeOutBack, duration: 800.ms),
          ],
          const SizedBox(height: 28),
          Center(
            child: FilledButton(
              onPressed: onNext,
              child: Text(number == total ? 'See my score' : 'Next question'),
            ),
          ).animate().fadeIn(delay: 500.ms),
        ],
      ],
    );
  }
}

enum _OptionState { idle, right, wrong, faded }

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.label, required this.state, required this.onTap});

  final String label;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, border) = switch (state) {
      _OptionState.idle => (c.ink, c.pearl, c.mist.withValues(alpha: 0.25)),
      _OptionState.right => (c.champagne, c.midnight, c.champagne),
      _OptionState.wrong => (c.rose.withValues(alpha: 0.18), c.rose, c.rose),
      _OptionState.faded => (c.ink.withValues(alpha: 0.5), c.mist, c.mist.withValues(alpha: 0.12)),
    };

    Widget tile = AnimatedContainer(
      duration: AppTheme.medium,
      curve: AppTheme.ease,
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(child: Text(label, style: context.text.bodyLarge?.copyWith(color: fg))),
                if (state == _OptionState.right) Icon(Icons.favorite, color: fg, size: 20),
                if (state == _OptionState.wrong) Icon(Icons.close_rounded, color: fg, size: 20),
              ],
            ),
          ),
        ),
      ),
    );

    if (state == _OptionState.wrong) {
      tile = tile.animate().shake(hz: 5, offset: const Offset(6, 0), duration: 450.ms);
    } else if (state == _OptionState.right) {
      tile = tile.animate().scaleXY(begin: 0.96, end: 1, curve: Curves.easeOutBack, duration: 400.ms);
    }
    return tile;
  }
}

class _Result extends ConsumerWidget {
  const _Result({super.key, required this.score, required this.total});

  final int score;
  final int total;

  String get _title {
    final ratio = total == 0 ? 1 : score / total;
    if (ratio >= 1) return 'Certified Soulmate';
    if (ratio >= 0.7) return 'Partner in Crime';
    if (ratio >= 0.4) return 'Sweet Detective';
    return 'We’ll Make New Memories';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('YOU SCORED', style: context.text.labelMedium?.copyWith(color: c.mist)),
            const SizedBox(height: 8),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: score),
              duration: Duration(milliseconds: 300 + 220 * math.max(score, 1)),
              builder: (context, v, _) => Text(
                '$v / $total',
                style: context.text.displayLarge?.copyWith(
                  color: c.champagne,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Your title:', style: context.text.bodyLarge?.copyWith(color: c.mist)),
            const SizedBox(height: 6),
            Text(_title, textAlign: TextAlign.center, style: context.text.displaySmall?.copyWith(fontStyle: FontStyle.italic))
                .animate()
                .fadeIn(delay: 900.ms, duration: AppTheme.slow)
                .scaleXY(begin: 0.85, curve: Curves.easeOutBack, duration: 700.ms),
            const SizedBox(height: 48),
            const NextChapterButton(chapter: Chapter.wishes).animate().fadeIn(delay: 1400.ms),
          ],
        ),
      ),
    );
  }
}
