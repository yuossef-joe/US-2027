import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/music.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import '../../shared/widgets/atmosphere.dart';
import '../../shared/widgets/heart.dart';

/// Chapter 0: a glowing heart that opens only for "your" date.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> with TickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  final _input = TextEditingController();
  final _focus = FocusNode();
  String? _message;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // She's busy typing: a good moment to decode the favourite photos.
    if (_precached) return;
    _precached = true;
    for (final m in ref.read(contentProvider).heroes()) {
      precacheImage(ResizeImage(AssetImage(m.asset), width: 900), context);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _shake.dispose();
    _burst.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final parts = _input.text.split('/');
    final expected = ref.read(contentProvider).unlockDate;
    final day = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
    final year = parts.length > 2 ? int.tryParse(parts[2]) : null;

    if (day == expected.day && month == expected.month && year == expected.year) {
      _focus.unfocus();
      HapticFeedback.mediumImpact();
      setState(() => _message = null);
      ref.read(musicProvider.notifier).start();
      await _burst.forward();
      if (mounted) await ref.read(progressProvider.notifier).unlock();
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _message = 'Not quite… try again ♡');
      _shake.forward(from: 0);
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = ref.watch(contentProvider);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Atmosphere(
        glowCenter: const Alignment(0, -0.35),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('FOR ${content.herName.toUpperCase()}',
                      style: context.text.labelMedium?.copyWith(color: c.champagne)),
                  const SizedBox(height: 40),
                  AnimatedBuilder(
                    animation: Listenable.merge([_pulse, _shake, _burst]),
                    builder: (context, child) {
                      final shake = math.sin(_shake.value * math.pi * 6) * 14 * (1 - _shake.value);
                      final pulse = 1 + 0.07 * Curves.easeInOut.transform(_pulse.value);
                      final burst = 1 + 5 * Curves.easeInCubic.transform(_burst.value);
                      return Opacity(
                        opacity: 1 - Curves.easeIn.transform(_burst.value),
                        child: Transform.translate(
                          offset: Offset(shake, 0),
                          child: Transform.scale(scale: pulse * burst, child: child),
                        ),
                      );
                    },
                    child: GlowHeart(size: 120, color: c.rose),
                  ),
                  const SizedBox(height: 44),
                  Text(
                    'Only you know\nthe way in.',
                    textAlign: TextAlign.center,
                    style: context.text.headlineLarge,
                  ).animate().fadeIn(duration: 900.ms, delay: 200.ms).slideY(begin: 0.15, curve: AppTheme.ease),
                  const SizedBox(height: 12),
                  Text(
                    content.unlockHint,
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge?.copyWith(color: c.mist),
                  ).animate().fadeIn(duration: 900.ms, delay: 500.ms),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _input,
                      focusNode: _focus,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: context.text.headlineSmall?.copyWith(letterSpacing: 2),
                      inputFormatters: [_DateMask()],
                      decoration: const InputDecoration(hintText: 'DD / MM / YYYY'),
                      onChanged: (v) {
                        if (_message != null) setState(() => _message = null);
                        if (v.length == 10) _check();
                      },
                      onSubmitted: (_) => _check(),
                    ),
                  ).animate().fadeIn(duration: 900.ms, delay: 800.ms),
                  SizedBox(
                    height: 48,
                    child: AnimatedSwitcher(
                      duration: AppTheme.medium,
                      child: _message == null
                          ? const SizedBox.shrink()
                          : Padding(
                              key: ValueKey(_message),
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(_message!, style: context.text.bodyMedium?.copyWith(color: c.rose)),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Formats digits as DD/MM/YYYY while typing.
class _DateMask extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(clipped[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
