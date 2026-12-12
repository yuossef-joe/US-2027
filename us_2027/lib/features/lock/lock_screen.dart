import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../core/music.dart';
import '../../data/content.dart';
import '../../data/gift_remote.dart';
import '../../data/progress.dart';
import '../../shared/media.dart';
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

  /// While checking with the server: null = idle, 0..1 = downloading.
  double? _progress;
  bool _busy = false;

  /// Name and question from the Studio, before the gift is downloaded.
  ({String herName, String unlockHint})? _hello;

  @override
  void initState() {
    super.initState();
    final remote = ref.read(giftRemoteProvider);
    if (remote != null && !ref.read(contentProvider).isRemote) {
      remote.hello().then((h) {
        if (mounted) setState(() => _hello = h);
      }, onError: (Object e) => debugPrint('hello failed: $e'));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // She's busy typing: a good moment to decode the favourite photos.
    if (_precached) return;
    _precached = true;
    for (final m in ref.read(contentProvider).heroes()) {
      precacheImage(ResizeImage(mediaImage(m.asset), width: 900), context);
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
    if (_busy) return;
    final parts = _input.text.split('/');
    final day = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
    final year = parts.length > 2 ? int.tryParse(parts[2]) : null;
    final content = ref.read(contentProvider);
    final remote = ref.read(giftRemoteProvider);

    // Already downloaded (or no server): the date is checked on the phone,
    // so this works offline at midnight too.
    if (remote == null || content.isRemote) {
      final expected = content.unlockDate;
      if (day == expected.day && month == expected.month && year == expected.year) {
        await _open();
        if (remote != null && mounted) unawaited(refreshGift(ref));
      } else {
        _wrong('Not quite… try again ♡');
      }
      return;
    }

    // First time: the server checks the date and hands over the gift.
    final date = (day == null || month == null || year == null) ? null : DateTime(year, month, day);
    if (date == null || date.month != month || date.day != day) return _wrong('Not quite… try again ♡');
    _focus.unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await remote.open(date, onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (!mounted) return;
      switch (result) {
        case WrongDate():
          _wrong('Not quite… try again ♡');
        case TooManyTries(:final minutes):
          _wrong('So many guesses! Take a breath and try again in $minutes minutes ♡');
        case Opened(:final content):
          ref.read(contentStoreProvider.notifier).replace(content);
          await _open();
      }
    } on GiftOffline catch (e) {
      debugPrint('Unlock offline: $e');
      if (mounted) _wrong('Connect to the internet for the very first opening ♡', clear: false);
    } catch (e) {
      debugPrint('Unlock failed: $e');
      if (mounted) _wrong('Something went wrong while wrapping your gift. Try once more ♡', clear: false);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _open() async {
    _focus.unfocus();
    HapticFeedback.mediumImpact();
    setState(() => _message = null);
    ref.read(musicProvider.notifier).start();
    await _burst.forward();
    if (mounted) await ref.read(progressProvider.notifier).unlock();
  }

  void _wrong(String message, {bool clear = true}) {
    HapticFeedback.heavyImpact();
    setState(() => _message = message);
    _shake.forward(from: 0);
    if (clear) _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = ref.watch(contentProvider);
    final herName = _hello?.herName ?? content.herName;
    final unlockHint = _hello?.unlockHint ?? content.unlockHint;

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
                  Text('FOR ${herName.toUpperCase()}',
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
                    unlockHint,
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
                    height: 72,
                    child: AnimatedSwitcher(
                      duration: AppTheme.medium,
                      child: _busy
                          ? Padding(
                              key: const ValueKey('busy'),
                              padding: const EdgeInsets.only(top: 16),
                              child: _Wrapping(progress: _progress),
                            )
                          : _message == null
                          ? const SizedBox.shrink()
                          : Padding(
                              key: ValueKey(_message),
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(
                                _message!,
                                textAlign: TextAlign.center,
                                style: context.text.bodyMedium?.copyWith(color: c.rose),
                              ),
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

/// Shown while the gift downloads on the very first opening.
class _Wrapping extends StatelessWidget {
  const _Wrapping({required this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pct = progress == null ? null : (progress! * 100).round();
    return SizedBox(
      width: 220,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: c.champagne,
              backgroundColor: c.pearl.withValues(alpha: 0.1),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            pct == null ? 'Checking…' : 'Wrapping your gift… $pct%',
            style: context.text.bodySmall?.copyWith(color: c.mist),
          ),
        ],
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
