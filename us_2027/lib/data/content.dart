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
    this.dir,
  });

  factory Memory.fromJson(int index, Map<String, dynamic> j, {String? dir}) => Memory(
        index: index,
        file: j['file'] as String,
        date: DateTime.parse(j['date'] as String),
        title: (j['title'] as String?) ?? '',
        caption: (j['caption'] as String?) ?? '',
        place: (j['place'] as String?) ?? '',
        hero: (j['hero'] as bool?) ?? false,
        scratch: (j['scratch'] as bool?) ?? false,
        dir: dir,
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

  /// Folder of downloaded photos; null for photos bundled with the app.
  final String? dir;

  /// Where the photo lives: a bundled asset key or a downloaded file path.
  /// Load it with `mediaImage` / `mediaBytes`, which handle both.
  String get asset => mediaPath(file, dir, 'assets/photos');
  String get heroTag => 'memory-$index';
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.rewardPhoto,
    this.dir,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> j, {String? dir}) => QuizQuestion(
        question: j['q'] as String,
        options: (j['options'] as List).cast<String>(),
        answer: j['answer'] as int,
        rewardPhoto: j['rewardPhoto'] as String?,
        dir: dir,
      );

  final String question;
  final List<String> options;
  final int answer;
  final String? rewardPhoto;
  final String? dir;

  String? get rewardAsset => rewardPhoto == null ? null : mediaPath(rewardPhoto!, dir, 'assets/photos');
}

/// A bundled asset key (`assets/...`) or, with [dir], a downloaded file.
String mediaPath(String file, String? dir, String assetFolder) => dir == null ? '$assetFolder/$file' : '$dir/$file';

/// When the countdown and fireworks happen.
enum MidnightMode {
  /// On the real New Year's Eve / New Year's Day.
  realTime,

  /// Straight after she finishes the wish jar, on any day.
  afterChapters,
}

/// Everything personal: from Supabase (cached on the phone) or, without a
/// connection to it, the bundled assets/data/memories.json.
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
    this.version,
  });

  /// [mediaDir]: where downloaded photos and the song are stored; null means
  /// bundled assets, where `song` is already a full asset key.
  factory Content.fromJson(Map<String, dynamic> j, {String? mediaDir}) {
    final raw = (j['memories'] as List).cast<Map<String, dynamic>>().toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    final heads = (j['monthHeadlines'] as Map<String, dynamic>? ?? const {})
        .map((k, v) => MapEntry(int.parse(k), v as String));
    return Content(
      herName: j['herName'] as String,
      hisName: j['hisName'] as String,
      unlockDate: DateTime.parse(j['unlockDate'] as String),
      unlockHint: (j['unlockHint'] as String?) ?? '',
      song: switch (j['song']) {
        final String s when mediaDir != null => '$mediaDir/$s',
        final String s => s,
        _ => null,
      },
      monthHeadlines: heads,
      memories: [for (var i = 0; i < raw.length; i++) Memory.fromJson(i, raw[i], dir: mediaDir)],
      quiz: [
        for (final q in (j['quiz'] as List? ?? const []).cast<Map<String, dynamic>>())
          QuizQuestion.fromJson(q, dir: mediaDir),
      ],
      hisWishes: (j['hisWishes'] as List? ?? const []).cast<String>(),
      letter: j['letter'] as String,
      signature: (j['signature'] as String?) ?? 'Forever yours',
      midnightMode: j['midnight'] == 'afterChapters' ? MidnightMode.afterChapters : MidnightMode.realTime,
      countdownSeconds: ((j['countdownSeconds'] as num?) ?? 20).toInt().clamp(11, 600),
      version: j['version'] as String?,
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

  /// Supabase content version; null for the bundled content.
  final String? version;

  /// True when this came from Supabase (and is stored on the phone).
  bool get isRemote => version != null;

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

/// What the app starts with; overridden in main().
final initialContentProvider = Provider<Content>(
  (ref) => throw UnimplementedError('initialContentProvider is overridden in main()'),
);

/// Holds the current content; replaced when a newer version is downloaded.
class ContentStore extends Notifier<Content> {
  @override
  Content build() => ref.watch(initialContentProvider);

  void replace(Content next) => state = next;
}

final contentStoreProvider = NotifierProvider<ContentStore, Content>(ContentStore.new);

/// Read this everywhere. Tests may override it with a fixed value.
final contentProvider = Provider<Content>((ref) => ref.watch(contentStoreProvider));
