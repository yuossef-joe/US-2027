import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/heart.dart';
import 'photo_atlas.dart';

class _Rocket {
  _Rocket(this.from, this.to, this.tile);
  final Offset from;
  final Offset to;
  final int tile;
  double age = 0;
  static const flight = 0.85;
}

class _Spark {
  _Spark(this.x, this.y, this.vx, this.vy, this.life, this.size, this.src, this.rotation);
  double x, y, vx, vy;
  final double life, size;
  final Rect src;
  double rotation;
  double age = 0;
}

class _Tile {
  _Tile(this.from, this.to, this.delay, this.src, this.rotation);
  final Offset from;
  final Offset to;
  final double delay;
  final Rect src;
  final double rotation;
}

/// Photo fireworks that end as a beating heart mosaic. Pure simulation:
/// call [update] every frame, then [paint].
class FireworksEngine {
  FireworksEngine(this.atlas);

  final PhotoAtlas atlas;
  final _rnd = math.Random();
  final _rockets = <_Rocket>[];
  final _sparks = <_Spark>[];
  final _tiles = <_Tile>[];

  /// Seconds of the opening show before the heart starts forming.
  static const showLength = 7.0;
  static const heartStart = 7.2;
  static const heartFlight = 1.8;

  /// When the heart has finished forming.
  static const heartFormed = heartStart + heartFlight + 1.0;

  double time = 0;
  double _nextLaunch = 0.15;
  bool _finaleFired = false;
  Size _size = Size.zero;

  /// Called when a rocket bursts (for haptics).
  VoidCallback? onBurst;

  void reset() {
    time = 0;
    _nextLaunch = 0.15;
    _finaleFired = false;
    _rockets.clear();
    _sparks.clear();
    _tiles.clear();
  }

  void update(double dt, Size size) {
    if (size.isEmpty) return;
    if (size != _size && _tiles.isNotEmpty) _buildHeart(size); // rotated / resized
    _size = size;
    time += dt;

    // Launch schedule: a steady show, a finale volley, then gentle ambience.
    if (time < showLength) {
      if (time >= _nextLaunch) {
        _launch(size);
        _nextLaunch = time + 0.38 + _rnd.nextDouble() * 0.4;
      }
      if (time > 5.6 && !_finaleFired) {
        _finaleFired = true;
        for (var i = 0; i < 5; i++) {
          _launch(size);
        }
      }
    } else if (time > heartFormed && time >= _nextLaunch) {
      _launch(size, small: true);
      _nextLaunch = time + 2.2 + _rnd.nextDouble() * 1.5;
    }
    if (time >= heartStart && _tiles.isEmpty) _buildHeart(size);

    for (final r in _rockets) {
      r.age += dt;
    }
    for (final r in _rockets.where((r) => r.age >= _Rocket.flight).toList()) {
      _rockets.remove(r);
      _burst(r.to, r.tile, small: time > heartFormed);
    }

    final drag = math.pow(0.12, dt).toDouble(); // velocity kept per second
    for (final s in _sparks) {
      s.age += dt;
      s.vy += 150 * dt; // gravity
      s.vx *= drag;
      s.vy *= drag;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.rotation += dt * 2;
    }
    _sparks.removeWhere((s) => s.age >= s.life);
  }

  void _launch(Size size, {bool small = false}) {
    final x = size.width * (0.15 + _rnd.nextDouble() * 0.7);
    final y = size.height * (small ? 0.08 + _rnd.nextDouble() * 0.12 : 0.14 + _rnd.nextDouble() * 0.32);
    _rockets.add(_Rocket(Offset(x + (_rnd.nextDouble() - 0.5) * 60, size.height + 10), Offset(x, y), _rnd.nextInt(atlas.count)));
  }

  void _burst(Offset at, int tile, {bool small = false}) {
    onBurst?.call();
    final count = small ? 36 : 90 + _rnd.nextInt(40);
    final power = small ? 140.0 : 260.0 + _rnd.nextDouble() * 120;
    for (var i = 0; i < count; i++) {
      final a = 2 * math.pi * i / count + _rnd.nextDouble() * 0.2;
      final v = power * (0.45 + _rnd.nextDouble() * 0.55);
      _sparks.add(_Spark(
        at.dx,
        at.dy,
        math.cos(a) * v,
        math.sin(a) * v,
        1.2 + _rnd.nextDouble() * 1.1,
        5 + _rnd.nextDouble() * 6,
        atlas.fragment(tile, _rnd, size: 18),
        _rnd.nextDouble() * math.pi,
      ));
    }
  }

  void _buildHeart(Size size) {
    _tiles.clear();
    final unit = math.min(size.width, size.height * 0.56) / 36;
    final center = Offset(size.width / 2, size.height * 0.38);
    final rnd = math.Random(2027);
    var k = 0;
    for (final layer in const [1.0, 0.82, 0.64, 0.46, 0.28, 0.1]) {
      final count = math.max(1, (46 * layer).round());
      for (var i = 0; i < count; i++) {
        final t = 2 * math.pi * i / count;
        final to = center + heartPoint(t) * unit * layer;
        final from = Offset(rnd.nextDouble() * size.width, size.height * (0.1 + rnd.nextDouble() * 0.9));
        final delay = (t / (2 * math.pi)) * 0.6 + (1 - layer) * 0.5;
        _tiles.add(_Tile(from, to, delay, atlas.tileRect(k++), (rnd.nextDouble() - 0.5) * 0.35));
      }
    }
  }

  void paint(Canvas canvas, Size size, {required Color glow, required Color trail}) {
    final img = atlas.image;

    // Rockets: a bright head and a short tail.
    final head = Paint()..color = glow;
    final tail = Paint()
      ..color = trail.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final r in _rockets) {
      final t = Curves.easeOutQuad.transform((r.age / _Rocket.flight).clamp(0, 1));
      final p = Offset.lerp(r.from, r.to, t)!;
      final back = Offset.lerp(r.from, r.to, math.max(0, t - 0.12))!;
      canvas.drawLine(back, p, tail);
      canvas.drawCircle(p, 2.6, head);
    }

    // Spark glow: grouped into four brightness buckets, additive.
    final buckets = List.generate(4, (_) => <double>[]);
    for (final s in _sparks) {
      final fade = 1 - s.age / s.life;
      buckets[(fade * 3.999).floor().clamp(0, 3)].addAll([s.x, s.y]);
    }
    for (var b = 0; b < 4; b++) {
      if (buckets[b].isEmpty) continue;
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.fromList(buckets[b]),
        Paint()
          ..blendMode = BlendMode.plus
          ..color = glow.withValues(alpha: 0.08 + 0.1 * b)
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );
    }

    // Sparks: tiny fragments of your photos, one GPU batch.
    if (_sparks.isNotEmpty) {
      final transforms = <RSTransform>[];
      final rects = <Rect>[];
      final colors = <Color>[];
      for (final s in _sparks) {
        final fade = math.pow(1 - s.age / s.life, 1.4).toDouble();
        transforms.add(RSTransform.fromComponents(
          rotation: s.rotation,
          scale: s.size / s.src.width,
          anchorX: s.src.width / 2,
          anchorY: s.src.height / 2,
          translateX: s.x,
          translateY: s.y,
        ));
        rects.add(s.src);
        colors.add(Color.fromRGBO(255, 255, 255, fade));
      }
      canvas.drawAtlas(img, transforms, rects, colors, BlendMode.modulate, null, Paint()..filterQuality = FilterQuality.low);
    }

    // The heart: every tile is one whole photo.
    if (_tiles.isNotEmpty) {
      final local = time - heartStart;
      final formed = local > heartFlight + 0.6;
      final beat = formed ? 1 + 0.035 * math.pow(math.sin((time - heartFormed) * math.pi * 1.1), 8) : 1.0;
      final center = Offset(size.width / 2, size.height * 0.38);
      final unit = math.min(size.width, size.height * 0.56) / 36;
      final tileSize = unit * 2.1;

      final transforms = <RSTransform>[];
      final rects = <Rect>[];
      final colors = <Color>[];
      for (final tile in _tiles) {
        final p = ((local - tile.delay) / heartFlight).clamp(0.0, 1.0);
        if (p <= 0) continue;
        final e = Curves.easeOutCubic.transform(p);
        final target = center + (tile.to - center) * beat;
        final pos = Offset.lerp(tile.from, target, e)!;
        transforms.add(RSTransform.fromComponents(
          rotation: tile.rotation * (1 - e * 0.6),
          scale: tileSize / PhotoAtlas.tile * (0.4 + 0.6 * e),
          anchorX: PhotoAtlas.tile / 2,
          anchorY: PhotoAtlas.tile / 2,
          translateX: pos.dx,
          translateY: pos.dy,
        ));
        rects.add(tile.src);
        colors.add(Color.fromRGBO(255, 255, 255, Curves.easeOut.transform(p)));
      }
      if (transforms.isNotEmpty) {
        canvas.drawAtlas(img, transforms, rects, colors, BlendMode.modulate, null, Paint()..filterQuality = FilterQuality.medium);
      }
    }
  }
}

class FireworksPainter extends CustomPainter {
  FireworksPainter({required this.engine, required Listenable frame, required this.glow, required this.trail})
      : super(repaint: frame);

  final FireworksEngine engine;
  final Color glow;
  final Color trail;

  @override
  void paint(Canvas canvas, Size size) => engine.paint(canvas, size, glow: glow, trail: trail);

  @override
  bool shouldRepaint(FireworksPainter old) => old.engine != engine || old.glow != glow || old.trail != trail;
}
