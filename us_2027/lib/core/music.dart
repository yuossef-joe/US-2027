import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../data/content.dart';
import '../shared/media.dart';

@immutable
class MusicState {
  const MusicState({this.available = false, this.playing = false, this.muted = false});

  /// A song is configured in the content file and loaded successfully.
  final bool available;
  final bool playing;
  final bool muted;

  MusicState copyWith({bool? available, bool? playing, bool? muted}) => MusicState(
        available: available ?? this.available,
        playing: playing ?? this.playing,
        muted: muted ?? this.muted,
      );
}

/// Background song: loops, fades in, pauses with the app.
class MusicController extends Notifier<MusicState> {
  static const _normalVolume = 0.75;

  AudioPlayer? _player;
  Timer? _fade;
  bool _starting = false;

  @override
  MusicState build() {
    ref.onDispose(() {
      _fade?.cancel();
      _player?.dispose();
    });
    return MusicState(available: ref.watch(contentProvider).song != null);
  }

  /// Safe to call many times; only the first call starts the song.
  Future<void> start() async {
    final song = ref.read(contentProvider).song;
    if (song == null || _player != null || _starting) return;
    _starting = true;
    try {
      final player = AudioPlayer();
      if (isAssetPath(song)) {
        await player.setAsset(song);
      } else {
        await player.setFilePath(song);
      }
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(0);
      _player = player;
      unawaited(player.play());
      state = state.copyWith(available: true, playing: true);
      _fadeTo(state.muted ? 0 : _normalVolume, const Duration(seconds: 4));
    } catch (e) {
      debugPrint('Music unavailable ($song): $e');
      state = state.copyWith(available: false);
    } finally {
      _starting = false;
    }
  }

  void toggleMute() {
    final muted = !state.muted;
    state = state.copyWith(muted: muted);
    _fadeTo(muted ? 0 : _normalVolume, const Duration(milliseconds: 600));
  }

  /// Turn it up for the final seconds before midnight.
  void swell() {
    if (!state.muted) _fadeTo(1, const Duration(seconds: 8));
  }

  void pause() => _player?.pause();

  void resume() {
    if (_player != null && state.playing) unawaited(_player!.play());
  }

  void _fadeTo(double target, Duration over) {
    final player = _player;
    if (player == null) return;
    _fade?.cancel();
    const step = Duration(milliseconds: 100);
    final steps = (over.inMilliseconds / step.inMilliseconds).ceil().clamp(1, 1000);
    final start = player.volume;
    var i = 0;
    _fade = Timer.periodic(step, (t) {
      i++;
      player.setVolume(start + (target - start) * (i / steps));
      if (i >= steps) t.cancel();
    });
  }
}

final musicProvider = NotifierProvider<MusicController, MusicState>(MusicController.new);
