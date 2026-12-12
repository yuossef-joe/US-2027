import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/routes.dart';

final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider is overridden in main()'),
);

class Progress {
  const Progress({
    required this.unlocked,
    required this.reached,
    required this.midnightSeen,
    required this.quizScore,
  });

  final bool unlocked;

  /// Furthest chapter she has opened.
  final Chapter reached;
  final bool midnightSeen;
  final int? quizScore;

  Progress copyWith({bool? unlocked, Chapter? reached, bool? midnightSeen, int? quizScore}) => Progress(
        unlocked: unlocked ?? this.unlocked,
        reached: reached ?? this.reached,
        midnightSeen: midnightSeen ?? this.midnightSeen,
        quizScore: quizScore ?? this.quizScore,
      );
}

class ProgressNotifier extends Notifier<Progress> {
  static const _unlocked = 'unlocked';
  static const _reached = 'reached';
  static const _midnight = 'midnightSeen';
  static const _quiz = 'quizScore';

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  Progress build() {
    final prefs = ref.watch(sharedPrefsProvider);
    final reached = prefs.getInt(_reached) ?? 0;
    return Progress(
      unlocked: prefs.getBool(_unlocked) ?? false,
      reached: Chapter.values[reached.clamp(0, Chapter.values.length - 1)],
      midnightSeen: prefs.getBool(_midnight) ?? false,
      quizScore: prefs.getInt(_quiz),
    );
  }

  Future<void> unlock() async {
    state = state.copyWith(unlocked: true);
    await _prefs.setBool(_unlocked, true);
  }

  /// Records that [chapter] is open. Never moves progress backwards.
  Future<void> reach(Chapter chapter) async {
    if (chapter.index <= state.reached.index) return;
    state = state.copyWith(reached: chapter);
    await _prefs.setInt(_reached, chapter.index);
  }

  Future<void> markMidnightSeen() async {
    if (state.midnightSeen) return;
    state = state.copyWith(midnightSeen: true);
    await _prefs.setBool(_midnight, true);
  }

  Future<void> saveQuizScore(int score) async {
    state = state.copyWith(quizScore: score);
    await _prefs.setInt(_quiz, score);
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, Progress>(ProgressNotifier.new);
