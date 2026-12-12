import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/music.dart';
import '../data/gift_remote.dart';
import '../data/progress.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class UsApp extends ConsumerStatefulWidget {
  const UsApp({super.key});

  @override
  ConsumerState<UsApp> createState() => _UsAppState();
}

class _UsAppState extends ConsumerState<UsApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Music should never keep playing when the app is in the background.
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(musicProvider.notifier).pause(),
      onShow: () => ref.read(musicProvider.notifier).resume(),
    );
    // Returning visit: the song picks up where the story does.
    if (ref.read(progressProvider).unlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(musicProvider.notifier).start();
        // Pick up anything edited in the Studio since last time.
        refreshGift(ref);
      });
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: const Color(0x00000000),
          systemNavigationBarColor: const Color(0x00000000),
        ),
        child: MaterialApp.router(
          title: 'Us ✨',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),
          themeMode: ThemeMode.dark,
          routerConfig: ref.watch(routerProvider),
        ),
      );
}
