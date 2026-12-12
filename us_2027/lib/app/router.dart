import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/clock.dart';
import '../data/progress.dart';
import '../features/countdown/countdown_screen.dart';
import '../features/keepsake/keepsake_screen.dart';
import '../features/lock/lock_screen.dart';
import '../features/midnight/midnight_screen.dart';
import '../features/quiz/quiz_screen.dart';
import '../features/sky/memory_detail_screen.dart';
import '../features/sky/sky_screen.dart';
import '../features/soon/soon_screen.dart';
import '../features/story/story_screen.dart';
import '../features/wish_jar/wish_jar_screen.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/celebration_colors.dart';

/// Slow fade with a slight settle, like a camera finding focus.
CustomTransitionPage<void> _chapterPage(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: AppTheme.slow,
      reverseTransitionDuration: AppTheme.medium,
      transitionsBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: AppTheme.ease);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.04, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );

/// Decides where she is allowed to be, given progress and the time.
@visibleForTesting
String? routeGuard(Progress progress, Phase phase, String location) {
  if (!progress.unlocked) return location == Routes.lock ? null : Routes.lock;

  if (location == Routes.lock || location == Routes.home) {
    if (phase == Phase.newYear) return progress.midnightSeen ? Chapter.keepsake.route : Chapter.midnight.route;
    return progress.reached.route; // re-checked below on the next pass
  }

  final countdown = Chapter.countdown.route;
  final midnight = Chapter.midnight.route;
  final keepsake = Chapter.keepsake.route;

  return switch (phase) {
    Phase.teaser when location == countdown || location == midnight || location == keepsake => Routes.soon,
    Phase.eve when location == midnight || location == keepsake => countdown,
    Phase.eve when location == Routes.soon => countdown,
    Phase.newYear when location == countdown || location == Routes.soon => midnight,
    _ => null,
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(progressProvider.select((p) => p.unlocked), (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final clock = ref.read(clockProvider);

  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) => routeGuard(ref.read(progressProvider), clock.phase, state.matchedLocation),
    routes: [
      GoRoute(path: Routes.home, builder: (_, _) => const SizedBox.shrink()),
      GoRoute(path: Routes.lock, pageBuilder: (_, s) => _chapterPage(s, const LockScreen())),
      GoRoute(path: Routes.soon, pageBuilder: (_, s) => _chapterPage(s, const SoonScreen())),
      GoRoute(
        path: Chapter.sky.route,
        pageBuilder: (_, s) => _chapterPage(s, const SkyScreen()),
        routes: [
          GoRoute(
            path: 'memory/:index',
            pageBuilder: (_, s) => CustomTransitionPage<void>(
              key: s.pageKey,
              opaque: false,
              barrierDismissible: true,
              barrierColor: CelebrationColors.barrier,
              transitionDuration: AppTheme.slow,
              reverseTransitionDuration: AppTheme.medium,
              child: MemoryDetailScreen(initialIndex: int.tryParse(s.pathParameters['index'] ?? '') ?? 0),
              transitionsBuilder: (_, animation, _, child) =>
                  FadeTransition(opacity: CurvedAnimation(parent: animation, curve: AppTheme.ease), child: child),
            ),
          ),
        ],
      ),
      GoRoute(path: Chapter.story.route, pageBuilder: (_, s) => _chapterPage(s, const StoryScreen())),
      GoRoute(path: Chapter.quiz.route, pageBuilder: (_, s) => _chapterPage(s, const QuizScreen())),
      GoRoute(path: Chapter.wishes.route, pageBuilder: (_, s) => _chapterPage(s, const WishJarScreen())),
      GoRoute(path: Chapter.countdown.route, pageBuilder: (_, s) => _chapterPage(s, const CountdownScreen())),
      GoRoute(path: Chapter.midnight.route, pageBuilder: (_, s) => _chapterPage(s, const MidnightScreen())),
      GoRoute(path: Chapter.keepsake.route, pageBuilder: (_, s) => _chapterPage(s, const KeepsakeScreen())),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
