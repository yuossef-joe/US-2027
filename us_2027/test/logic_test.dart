import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:us_2027/app/router.dart';
import 'package:us_2027/app/routes.dart';
import 'package:us_2027/core/clock.dart';
import 'package:us_2027/data/content.dart';
import 'package:us_2027/data/progress.dart';

Progress progress({bool unlocked = true, Chapter reached = Chapter.sky, bool midnightSeen = false}) =>
    Progress(unlocked: unlocked, reached: reached, midnightSeen: midnightSeen, quizScore: null);

void main() {
  group('Clock.phaseAt', () {
    test('switches exactly at Dec 31 and at midnight', () {
      expect(Clock.phaseAt(DateTime(2026, 12, 30, 23, 59, 59)), Phase.teaser);
      expect(Clock.phaseAt(DateTime(2026, 12, 31)), Phase.eve);
      expect(Clock.phaseAt(DateTime(2026, 12, 31, 23, 59, 59, 999)), Phase.eve);
      expect(Clock.phaseAt(DateTime(2027, 1, 1)), Phase.newYear);
    });

    test('story mode: scheduling midnight jumps to the last seconds of 2026', () {
      final clock = Clock(DateTime(2026, 12, 20).difference(DateTime.now()));
      expect(clock.phase, Phase.teaser);
      clock.scheduleMidnightIn(const Duration(seconds: 20));
      expect(clock.phase, Phase.eve);
      final left = Moments.midnight.difference(clock.now()).inSeconds;
      expect(left, inInclusiveRange(18, 20));

      // A second call never resets the moment.
      clock.scheduleMidnightIn(const Duration(minutes: 5));
      expect(Moments.midnight.difference(clock.now()).inSeconds, lessThanOrEqualTo(20));
    });

    test('story mode does nothing once the real eve has come', () {
      final clock = Clock(DateTime(2026, 12, 31, 20).difference(DateTime.now()));
      clock.scheduleMidnightIn(const Duration(seconds: 20));
      expect(clock.midnightScheduled, isFalse);
    });

    test('fake clock keeps ticking from its start time', () {
      final start = DateTime(2026, 12, 31, 23, 59, 50);
      final clock = Clock(start.difference(DateTime.now()));
      expect(clock.now().difference(start).inSeconds.abs(), lessThanOrEqualTo(1));
      expect(clock.phase, Phase.eve);
    });
  });

  group('routeGuard', () {
    test('everything leads to the lock until unlocked', () {
      final locked = progress(unlocked: false);
      expect(routeGuard(locked, Phase.newYear, Chapter.midnight.route), Routes.lock);
      expect(routeGuard(locked, Phase.teaser, Routes.home), Routes.lock);
      expect(routeGuard(locked, Phase.teaser, Routes.lock), isNull);
    });

    test('opening the app resumes at the furthest chapter', () {
      expect(routeGuard(progress(reached: Chapter.quiz), Phase.teaser, Routes.home), Chapter.quiz.route);
      expect(routeGuard(progress(), Phase.teaser, Routes.lock), Chapter.sky.route);
    });

    test('teaser: countdown, midnight and keepsake are not open yet', () {
      for (final ch in [Chapter.countdown, Chapter.midnight, Chapter.keepsake]) {
        expect(routeGuard(progress(), Phase.teaser, ch.route), Routes.soon);
      }
      expect(routeGuard(progress(), Phase.teaser, Chapter.wishes.route), isNull);
    });

    test('eve: the countdown is open, midnight waits for it', () {
      expect(routeGuard(progress(), Phase.eve, Chapter.countdown.route), isNull);
      expect(routeGuard(progress(), Phase.eve, Chapter.midnight.route), Chapter.countdown.route);
      expect(routeGuard(progress(), Phase.eve, Routes.soon), Chapter.countdown.route);
    });

    test('new year: opening the app goes to midnight, then the keepsake once seen', () {
      expect(routeGuard(progress(), Phase.newYear, Routes.home), Chapter.midnight.route);
      expect(routeGuard(progress(midnightSeen: true), Phase.newYear, Routes.home), Chapter.keepsake.route);
      expect(routeGuard(progress(), Phase.newYear, Chapter.countdown.route), Chapter.midnight.route);
      expect(routeGuard(progress(), Phase.newYear, Chapter.sky.route), isNull);
    });
  });

  group('Content', () {
    late Content content;

    setUpAll(() {
      final json = jsonDecode(File('assets/data/memories.json').readAsStringSync()) as Map<String, dynamic>;
      content = Content.fromJson(json);
    });

    test('memories.json parses and every photo file exists', () {
      expect(content.memories, isNotEmpty);
      for (final m in content.memories) {
        expect(File(m.asset).existsSync(), isTrue, reason: '${m.asset} is listed but missing');
      }
      for (final q in content.quiz) {
        expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.question);
        if (q.rewardAsset != null) expect(File(q.rewardAsset!).existsSync(), isTrue, reason: q.rewardAsset);
      }
    });

    test('memories are sorted by date and indexed in order', () {
      for (var i = 0; i < content.memories.length; i++) {
        expect(content.memories[i].index, i);
        if (i > 0) expect(!content.memories[i].date.isBefore(content.memories[i - 1].date), isTrue);
      }
    });

    test('heroes fall back to an even spread when none are marked', () {
      final json = jsonDecode(File('assets/data/memories.json').readAsStringSync()) as Map<String, dynamic>;
      for (final m in (json['memories'] as List).cast<Map<String, dynamic>>()) {
        m['hero'] = false;
      }
      final unmarked = Content.fromJson(json);
      final heroes = unmarked.heroes(6);
      expect(heroes, hasLength(6));
      expect(heroes.toSet(), hasLength(6));
    });
  });
}
