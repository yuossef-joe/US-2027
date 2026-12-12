import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'data/content.dart';
import 'data/gift_remote.dart';
import 'data/progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final (prefs, bundled, remote) = await (
    SharedPreferences.getInstance(),
    Content.load(),
    remoteEnabled ? GiftRemote.create() : Future<GiftRemote?>.value(),
  ).wait;
  // The downloaded gift wins; the bundled one is only a stand-in until then.
  final cached = await remote?.loadCached();
  final content = cached ?? bundled;
  // Opened before with the stand-in content only: ask for the date again so
  // the real gift gets downloaded.
  if (remote != null && cached == null) await prefs.remove('unlocked');

  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        initialContentProvider.overrideWithValue(content),
        giftRemoteProvider.overrideWithValue(remote),
      ],
      child: const UsApp(),
    ),
  );
}
