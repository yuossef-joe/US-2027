import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/celebration_colors.dart';
import '../../data/content.dart';
import '../../shared/widgets/atmosphere.dart';
import '../../shared/widgets/chapter_scaffold.dart';
import '../../shared/widgets/heart.dart';
import '../../shared/widgets/photo.dart';

/// The "Our 2026" poster, saved to her gallery.
class KeepsakeScreen extends ConsumerStatefulWidget {
  const KeepsakeScreen({super.key});

  @override
  ConsumerState<KeepsakeScreen> createState() => _KeepsakeScreenState();
}

class _KeepsakeScreenState extends ConsumerState<KeepsakeScreen> {
  final _posterKey = GlobalKey();
  bool _saving = false;
  bool _saved = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final c = context.colors;
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        throw const _NoAccess();
      }
      final boundary = _posterKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3); // 1080 × 1920
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Gal.putImageBytes(png!.buffer.asUint8List(), name: 'our_2026');
      HapticFeedback.mediumImpact();
      setState(() => _saved = true);
      messenger.showSnackBar(SnackBar(content: Text('Saved to your gallery ♡', style: TextStyle(color: c.pearl))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(
          e is _NoAccess ? 'Allow photo access to save the poster.' : 'Couldn’t save the poster. Try again?',
          style: TextStyle(color: c.pearl),
        ),
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);

    return ChapterScaffold(
      chapter: Chapter.keepsake,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          Text('Something to keep.', style: context.text.displaySmall)
              .animate()
              .fadeIn(duration: 900.ms)
              .slideY(begin: 0.2, curve: AppTheme.ease),
          const SizedBox(height: 24),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _posterKey,
                    child: _Poster(content: content),
                  ),
                ),
              ),
            ),
          ).animate().fadeIn(delay: 300.ms, duration: AppTheme.slow).scaleXY(begin: 0.94, curve: AppTheme.ease),
          const SizedBox(height: 28),
          Center(
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_saved ? Icons.check_rounded : Icons.download_rounded),
              label: Text(_saved ? 'Saved — save again?' : 'Save to my gallery'),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => context.go(Chapter.sky.route),
              child: const Text('Back to our sky'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoAccess implements Exception {
  const _NoAccess();
}

/// Laid out at a fixed 360 × 640 so the export is always 1080 × 1920.
class _Poster extends StatelessWidget {
  const _Poster({required this.content});

  final Content content;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final photos = content.heroes(9);
    final months = content.byMonth.length;
    final quote = content.letter
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .firstWhere((p) => p.length > 40 && !p.endsWith(','), orElse: () => '');
    final firstSentence = quote.isEmpty ? '' : quote.split(RegExp(r'(?<=[.!?])\s')).first;

    return SizedBox(
      width: 360,
      height: 640,
      child: ColoredBox(
        color: c.midnight,
        child: Atmosphere(
          glow: 1.3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('OUR', style: context.text.labelMedium?.copyWith(color: c.champagne)),
                    const Spacer(),
                    GlowHeart(size: 18, color: c.rose),
                  ],
                ),
                Text('2026', style: context.text.displayLarge?.copyWith(fontSize: 88, color: c.pearl)),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    childAspectRatio: 0.8,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (final m in photos)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Photo(m.asset, decodeWidth: 400),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (firstSentence.isNotEmpty)
                  Text(
                    '“$firstSentence”',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(fontFamily: AppTheme.serif, fontStyle: FontStyle.italic),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Stat(value: '${content.memories.length}', label: 'MEMORIES'),
                    _Stat(value: '$months', label: 'MONTHS'),
                    const _Stat(value: '1', label: 'US'),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: c.champagne.withValues(alpha: 0.3), height: 1),
                const SizedBox(height: 10),
                Text(
                  '${content.herName.toUpperCase()} & ${content.hisName.toUpperCase()}  ·  01.01.2027',
                  style: context.text.labelSmall?.copyWith(color: c.mist),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: context.text.headlineMedium?.copyWith(color: context.colors.champagne)),
            Text(label, style: context.text.labelSmall?.copyWith(color: context.colors.mist)),
          ],
        ),
      );
}
