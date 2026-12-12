import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content.dart';
import '../../shared/media.dart';

/// The favourite photos packed into one GPU texture, as square tiles, so
/// thousands of sparks can be drawn in a single `drawAtlas` call.
class PhotoAtlas {
  PhotoAtlas(this.image, this.count);

  static const tile = 128.0;
  static const columns = 4;

  final ui.Image image;
  final int count;

  Rect tileRect(int i) {
    final k = i % count;
    return Rect.fromLTWH((k % columns) * tile, (k ~/ columns) * tile, tile, tile);
  }

  /// A small random fragment of photo [i]: one spark.
  Rect fragment(int i, math.Random rnd, {double size = 20}) {
    final t = tileRect(i);
    final x = t.left + rnd.nextDouble() * (tile - size);
    final y = t.top + rnd.nextDouble() * (tile - size);
    return Rect.fromLTWH(x, y, size, size);
  }

  static Future<PhotoAtlas> build(List<String> assets) async {
    final decoded = await Future.wait(assets.map((asset) async {
      try {
        final codec = await ui.instantiateImageCodec(await mediaBytes(asset), targetWidth: 256);
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      } catch (_) {
        return null; // A broken photo just doesn't become a firework.
      }
    }));
    final images = decoded.whereType<ui.Image>().toList();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (images.isEmpty) {
      // No photos yet: golden sparks instead of photo sparks.
      const rect = Rect.fromLTWH(0, 0, tile, tile);
      canvas.drawRect(
        rect,
        Paint()..shader = const LinearGradient(colors: [Color(0xFFE8C987), Color(0xFFF2A7B5)]).createShader(rect),
      );
      final atlas = await recorder.endRecording().toImage(tile.toInt(), tile.toInt());
      return PhotoAtlas(atlas, 1);
    }
    final rows = (images.length / columns).ceil();
    for (var i = 0; i < images.length; i++) {
      final img = images[i];
      final side = math.min(img.width, img.height).toDouble();
      final src = Rect.fromLTWH((img.width - side) / 2, (img.height - side) / 2, side, side);
      final dst = Rect.fromLTWH((i % columns) * tile, (i ~/ columns) * tile, tile, tile);
      canvas.drawImageRect(img, src, dst, paint);
    }
    final atlas = await recorder.endRecording().toImage((columns * tile).toInt(), (rows * tile).toInt());
    for (final img in images) {
      img.dispose();
    }
    return PhotoAtlas(atlas, images.length);
  }
}

final photoAtlasProvider = FutureProvider<PhotoAtlas>((ref) async {
  final heroes = ref.watch(contentProvider).heroes(12);
  final atlas = await PhotoAtlas.build([for (final m in heroes) m.asset]);
  ref.onDispose(atlas.image.dispose);
  return atlas;
});
