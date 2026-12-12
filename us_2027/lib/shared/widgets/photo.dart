import 'package:material_ui/material_ui.dart';

import '../../app/theme/celebration_colors.dart';
import '../media.dart';

/// A photo (bundled or downloaded), decoded at a sensible size, with a soft fallback.
class Photo extends StatelessWidget {
  const Photo(this.asset, {super.key, this.decodeWidth = 900, this.fit = BoxFit.cover});

  final String asset;

  /// Physical pixel width to decode at. Keep small for thumbnails.
  final int decodeWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image(
        image: ResizeImage.resizeIfNeeded(decodeWidth, null, mediaImage(asset)),
        fit: fit,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, sync) => sync
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                child: child,
              ),
        errorBuilder: (context, _, _) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.colors.ink, context.colors.rose.withValues(alpha: 0.4)],
            ),
          ),
          child: Center(child: Icon(Icons.favorite, color: context.colors.pearl.withValues(alpha: 0.6))),
        ),
      );
}

/// A tilted instant photo with a handwritten-style caption.
class Polaroid extends StatelessWidget {
  const Polaroid({
    super.key,
    required this.asset,
    this.caption,
    this.angle = 0,
    this.heroTag,
    this.decodeWidth = 900,
    this.photo,
    this.child,
  });

  final String asset;
  final String? caption;

  /// Rotation in radians; keep within about ±0.06 for a natural tilt.
  final double angle;
  final Object? heroTag;
  final int decodeWidth;

  /// Replaces the default photo widget (e.g. a parallax photo).
  final Widget? photo;

  /// Optional overlay on the photo (e.g. a scratch card).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: AspectRatio(aspectRatio: 4 / 5, child: photo ?? Photo(asset, decodeWidth: decodeWidth)),
    );
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);

    return Transform.rotate(
      angle: angle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.paper,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(color: c.midnight.withValues(alpha: 0.55), blurRadius: 28, offset: const Offset(0, 14)),
            BoxShadow(color: c.champagne.withValues(alpha: 0.08), blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(children: [image, if (child != null) Positioned.fill(child: child!)]),
              SizedBox(
                height: 56,
                child: Center(
                  child: caption == null || caption!.isEmpty
                      ? null
                      : Text(
                          caption!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: context.text.titleLarge?.copyWith(
                            color: c.midnight,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            fontSize: 17,
                          ),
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
