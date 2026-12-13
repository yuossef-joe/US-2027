import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:us_2027/app/app.dart';
import 'package:us_2027/app/router.dart';
import 'package:us_2027/app/routes.dart';
import 'package:us_2027/core/clock.dart';
import 'package:us_2027/features/countdown/countdown_screen.dart';
import 'package:us_2027/data/content.dart';
import 'package:us_2027/data/progress.dart';

Future<ProviderContainer> pumpApp(WidgetTester tester, {required DateTime now, Map<String, Object> saved = const {}}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final content = await tester.runAsync(Content.load);
  await tester.binding.setSurfaceSize(const Size(400, 860));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final container = ProviderContainer(overrides: [
    sharedPrefsProvider.overrideWithValue(prefs),
    contentProvider.overrideWithValue(content!),
    clockProvider.overrideWithValue(Clock(now.difference(DateTime.now()))),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const UsApp()));
  await settle(tester);
  return container;
}

/// Steps through real frames (a single long pump renders only one frame).
Future<void> settle(WidgetTester tester, [Duration total = const Duration(seconds: 2)]) async {
  for (var t = Duration.zero; t < total; t += const Duration(milliseconds: 50)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('wrong date is refused, the right one opens the sky', (tester) async {
    final container = await pumpApp(tester, now: DateTime(2026, 12, 20));
    final content = container.read(contentProvider);

    expect(find.text('Only you know\nthe way in.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '01011999');
    await settle(tester, const Duration(seconds: 1));
    expect(find.text('Not quite… try again ♡'), findsOneWidget);
    expect(container.read(progressProvider).unlocked, isFalse);

    final d = content.unlockDate;
    final typed = '${d.day.toString().padLeft(2, '0')}${d.month.toString().padLeft(2, '0')}${d.year}';
    await tester.enterText(find.byType(TextField), typed);
    await settle(tester, const Duration(seconds: 3));

    expect(container.read(progressProvider).unlocked, isTrue);
    expect(find.text('Every star is\na moment with you.'), findsOneWidget);
  });

  testWidgets('every launch asks for the date again, then resumes her chapter', (tester) async {
    // A returning visit: unlocked and on Chapter II last time.
    final container = await pumpApp(
      tester,
      now: DateTime(2026, 12, 20),
      saved: {'unlocked': true, 'reached': Chapter.story.index},
    );
    expect(container.read(progressProvider).unlocked, isFalse);
    expect(find.text('Only you know\nthe way in.'), findsOneWidget);

    final d = container.read(contentProvider).unlockDate;
    await tester.enterText(
      find.byType(TextField),
      '${d.day.toString().padLeft(2, '0')}${d.month.toString().padLeft(2, '0')}${d.year}',
    );
    await settle(tester, const Duration(seconds: 3));

    expect(container.read(progressProvider).unlocked, isTrue);
    expect(container.read(routerProvider).state.matchedLocation, Chapter.story.route);
    // The unlock itself is never saved.
    expect(container.read(sharedPrefsProvider).containsKey('unlocked'), isFalse);
  });

  testWidgets('before New Year’s Eve the countdown shows “not yet”', (tester) async {
    final container = await pumpApp(tester, now: DateTime(2026, 12, 20));
    await container.read(progressProvider.notifier).unlock();
    await container.read(progressProvider.notifier).reach(Chapter.countdown);
    container.read(routerProvider).go(Chapter.countdown.route);
    await settle(tester);

    expect(find.text('Not yet, my love.'), findsOneWidget);
    expect(find.text('11'), findsOneWidget); // Dec 20 → Dec 31
  });

  testWidgets('on New Year’s Eve the countdown runs and hands over to midnight', (tester) async {
    final container = await pumpApp(tester, now: DateTime(2026, 12, 31, 23, 59, 58));
    await container.read(progressProvider.notifier).unlock();
    container.read(routerProvider).go(Chapter.countdown.route);
    await settle(tester);
    expect(find.byType(CountdownScreen), findsOneWidget);

    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 4)));
    await settle(tester, const Duration(seconds: 3));
    expect(container.read(routerProvider).state.matchedLocation, Chapter.midnight.route);
    expect(container.read(progressProvider).midnightSeen, isTrue);

    // Stop the endless fireworks ticker before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('story mode: finishing the wish jar starts the countdown on any day', (tester) async {
    final container = await pumpApp(tester, now: DateTime(2026, 12, 20));
    expect(container.read(contentProvider).midnightMode, MidnightMode.afterChapters);
    await container.read(progressProvider.notifier).unlock();
    container.read(routerProvider).go(Chapter.wishes.route);
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'Travel somewhere new together');
    await settle(tester, const Duration(milliseconds: 300));
    final drop = find.textContaining('Fold & drop');
    await tester.scrollUntilVisible(drop, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(drop);
    await settle(tester, const Duration(seconds: 2));

    final next = find.text('Chapter V: Countdown');
    await tester.scrollUntilVisible(next, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(next);
    await settle(tester);

    expect(find.byType(CountdownScreen), findsOneWidget);
    expect(find.text('Not yet, my love.'), findsNothing);
    final left = Moments.midnight.difference(container.read(clockProvider).now()).inSeconds;
    expect(left, inInclusiveRange(15, 20));
  });
}
