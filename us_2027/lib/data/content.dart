import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One photo and its story.
class Memory {
  const Memory({
    required this.index,
    required this.file,
    required this.date,
    required this.title,
    required this.caption,
    required this.place,
    required this.hero,
    required this.scratch,
  });

  factory Memory.fromJson(int index, Map<String, dynamic> j) => Memory(
        index: index,
        file: j['file'] as String,
        date: DateTime.parse(j['date'] as String),
        title: (j['title'] as String?) ?? '',
        caption: (j['caption'] as String?) ?? '',
        place: (j['place'] as String?) ?? '',
        hero: (j['hero'] as bool?) ?? false,
        scratch: (j['scratch'] as bool?) ?? false,
      );

  /// Position in the date-sorted list; also the hero tag and route id.
  final int index;
  final String file;
  final DateTime date;
  final String title;
  final String caption;
  final String place;

  /// Favourites: used for fireworks, countdown background and the poster.
  final bool hero;

  /// Hidden under gold foil in the story chapter.
  final bool scratch;

  String get asset => 'assets/photos/$file';
  String get heroTag => 'memory-$index';
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.rewardPhoto,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        question: j['q'] as String,
        options: (j['options'] as List).cast<String>(),
        answer: j['answer'] as int,
        rewardPhoto: j['rewardPhoto'] as String?,
      );

  final String question;
  final List<String> options;
  final int answer;
  final String? rewardPhoto;

  String? get rewardAsset => rewardPhoto == null ? null : 'assets/photos/$rewardPhoto';
}

/// When the countdown and fireworks happen.
enum MidnightMode {
  /// On the real New Year's Eve / New Year's Day.
  realTime,

  /// Straight after she finishes the wish jar, on any day.
  afterChapters,
}

/// Everything personal lives in assets/data/memories.json.
class Content {
  const Content({
    required this.herName,
    required this.hisName,
    required this.unlockDate,
    required this.unlockHint,
    required this.song,
    required this.monthHeadlines,
    required this.memories,
    required this.quiz,
    required this.hisWishes,
    required this.letter,
    required this.signature,
    this.midnightMode = MidnightMode.realTime,
    this.countdownSeconds = 20,
  });

  factory Content.fromJson(Map<String, dynamic> j) {
    final raw = (j['memories'] as List).cast<Map<String, dynamic>>().toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    final heads = (j['monthHeadlines'] as Map<String, dynamic>? ?? const {})
        .map((k, v) => MapEntry(int.parse(k), v as String));
    return Content(
      herName: j['herName'] as String,
      hisName: j['hisName'] as String,
      unlockDate: DateTime.parse(j['unlockDate'] as String),
      unlockHint: (j['unlockHint'] as String?) ?? '',
      song: j['song'] as String?,
      monthHeadlines: heads,
      memories: [for (var i = 0; i < raw.length; i++) Memory.fromJson(i, raw[i])],
      quiz: (j['quiz'] as List? ?? const []).cast<Map<String, dynamic>>().map(QuizQuestion.fromJson).toList(),
      hisWishes: (j['hisWishes'] as List? ?? const []).cast<String>(),
      letter: j['letter'] as String,
      signature: (j['signature'] as String?) ?? 'Forever yours',
      midnightMode: j['midnight'] == 'afterChapters' ? MidnightMode.afterChapters : MidnightMode.realTime,
      countdownSeconds: ((j['countdownSeconds'] as num?) ?? 20).toInt().clamp(11, 600),
    );
  }

  final String herName;
  final String hisName;
  final DateTime unlockDate;
  final String unlockHint;
  final String? song;
  final Map<int, String> monthHeadlines;
  final List<Memory> memories;
  final List<QuizQuestion> quiz;
  final List<String> hisWishes;
  final String letter;
  final String signature;
  final MidnightMode midnightMode;

  /// Story mode: how long the countdown runs before the fireworks.
  final int countdownSeconds;

  /// Favourite photos; if none are marked, an even spread across the year.
  List<Memory> heroes([int max = 12]) {
    final marked = memories.where((m) => m.hero).toList();
    if (marked.isNotEmpty) return marked.take(max).toList();
    if (memories.length <= max) return memories;
    final step = memories.length / max;
    return [for (var i = 0; i < max; i++) memories[(i * step).floor()]];
  }

  /// Memories grouped by month (1–12), in calendar order.
  Map<int, List<Memory>> get byMonth {
    final map = <int, List<Memory>>{};
    for (final m in memories) {
      map.putIfAbsent(m.date.month, () => []).add(m);
    }
    return Map.fromEntries(map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  static Future<Content> load() async {
    final raw = await rootBundle.loadString('assets/data/memories.json');
    return Content.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}

/// Loaded once in main() before the first frame, then overridden.
final contentProvider = Provider<Content>(
  (ref) => throw UnimplementedError('contentProvider is overridden in main()'),
);
