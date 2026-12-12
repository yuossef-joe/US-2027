import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';

/// The love letter on warm paper, writing itself. Tap to show it all.
class LetterView extends StatefulWidget {
  const LetterView({
    super.key,
    required this.letter,
    required this.signature,
    required this.name,
    required this.onClose,
    required this.onContinue,
  });

  final String letter;
  final String signature;
  final String name;
  final VoidCallback onClose;
  final VoidCallback onContinue;

  @override
  State<LetterView> createState() => _LetterViewState();
}

class _LetterViewState extends State<LetterView> with SingleTickerProviderStateMixin {
  static const _perChar = Duration(milliseconds: 26);

  late final AnimationController _write = AnimationController(
    vsync: this,
    duration: _perChar * widget.letter.length,
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _write.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_done) {
        HapticFeedback.lightImpact();
        setState(() => _done = true);
      }
    });
    Future<void>.delayed(AppTheme.slow, () {
      if (mounted) _write.forward();
    });
  }

  @override
  void dispose() {
    _write.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = context.text.headlineSmall?.copyWith(color: c.midnight, height: 1.55, fontSize: 20);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_write.isAnimating) _write.value = 1;
      },
      child: ColoredBox(
        color: c.paper,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 24),
                  Expanded(
                    child: Text('1 JANUARY 2027', style: context.text.labelMedium?.copyWith(color: c.mist)),
                  ),
                  IconButton(
                    tooltip: 'Back to the sky',
                    onPressed: widget.onClose,
                    icon: Icon(Icons.keyboard_arrow_down_rounded, color: c.midnight),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedBuilder(
                        animation: _write,
                        builder: (context, _) {
                          final shown = (widget.letter.length * _write.value).round();
                          return Text.rich(
                            TextSpan(children: [
                              TextSpan(text: widget.letter.substring(0, shown)),
                              TextSpan(
                                text: widget.letter.substring(shown),
                                style: TextStyle(color: c.midnight.withValues(alpha: 0)),
                              ),
                            ]),
                            style: body,
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                      if (_done) ...[
                        Text(
                          '${widget.signature},',
                          style: body?.copyWith(fontStyle: FontStyle.italic),
                        ).animate().fadeIn(duration: AppTheme.slow),
                        Text(
                          widget.name,
                          style: context.text.displaySmall?.copyWith(color: c.rose, fontStyle: FontStyle.italic),
                        ).animate().fadeIn(delay: 400.ms, duration: 900.ms).slideX(begin: -0.05, curve: AppTheme.ease),
                        const SizedBox(height: 48),
                        Center(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: c.midnight, foregroundColor: c.champagne),
                            onPressed: widget.onContinue,
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('Our keepsake'),
                          ),
                        ).animate().fadeIn(delay: 1200.ms, duration: AppTheme.slow),
                      ] else
                        Center(
                          child: Text('tap to read it all at once',
                              style: context.text.labelSmall?.copyWith(color: c.mist)),
                        ),
                    ],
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
