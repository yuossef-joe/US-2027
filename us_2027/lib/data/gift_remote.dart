import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'content.dart';

/// The gift lives in Supabase and is edited from the Studio website. The phone
/// downloads it through the `gift` edge function after she types the secret
/// date, then keeps a full copy (photos, song, words) for offline use.
///
/// The publishable key is meant for apps: it only reaches the edge function,
/// which checks the date before handing anything out.
const _endpoint = 'https://qdoxdcxzrshvgighfbhl.supabase.co/functions/v1/gift';
const _publishableKey = 'sb_publishable_t9SgqnxX2-jy5yo0iu4UMw_jLjCSPka';

/// `--dart-define=GIFT_REMOTE=false` builds an app that only uses the bundled content.
const remoteEnabled = bool.fromEnvironment('GIFT_REMOTE', defaultValue: true);

/// No connection, or the server could not be reached.
class GiftOffline implements Exception {
  const GiftOffline(this.cause);
  final Object cause;
  @override
  String toString() => 'GiftOffline($cause)';
}

sealed class OpenResult {
  const OpenResult();
}

class WrongDate extends OpenResult {
  const WrongDate();
}

class TooManyTries extends OpenResult {
  const TooManyTries(this.minutes);
  final int minutes;
}

class Opened extends OpenResult {
  const Opened(this.content);
  final Content content;
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class GiftRemote {
  GiftRemote({required this.root, http.Client? client}) : _http = client ?? http.Client();

  /// Folder for content.json and media/.
  final Directory root;
  final http.Client _http;

  static Future<GiftRemote> create() async {
    final docs = await getApplicationSupportDirectory();
    return GiftRemote(root: Directory('${docs.path}/gift'));
  }

  Directory get _media => Directory('${root.path}/media');
  File get _contentFile => File('${root.path}/content.json');

  /// The last downloaded gift, if there is one.
  Future<Content?> loadCached() async {
    try {
      if (!await _contentFile.exists()) return null;
      final j = jsonDecode(await _contentFile.readAsString()) as Map<String, dynamic>;
      return Content.fromJson(j, mediaDir: _media.path);
    } catch (e) {
      debugPrint('Cached gift unreadable: $e');
      return null;
    }
  }

  /// Her name and the lock question, before she has unlocked anything.
  Future<({String herName, String unlockHint})> hello() async {
    final j = await _post({'action': 'hello'});
    return (herName: j.body['herName'] as String, unlockHint: j.body['unlockHint'] as String);
  }

  /// Checks [date] with the server and returns the gift, downloading only
  /// what changed since [current]. [onProgress] gets 0..1 while downloading.
  Future<OpenResult> open(DateTime date, {Content? current, void Function(double)? onProgress}) async {
    final res = await _post({
      'action': 'open',
      'unlockDate': isoDate(date),
      if (current?.version != null) 'knownVersion': current!.version,
    });
    switch (res.status) {
      case 403:
        return const WrongDate();
      case 429:
        return TooManyTries((res.body['retryInMinutes'] as num?)?.toInt() ?? 15);
      case 200 when res.body['unchanged'] == true && current != null:
        return Opened(current);
      case 200:
        return Opened(await _store(res.body, onProgress));
      default:
        throw GiftOffline('HTTP ${res.status}: ${res.body['error']}');
    }
  }

  Future<({int status, Map<String, dynamic> body})> _post(Map<String, Object?> body) async {
    try {
      final r = await _http
          .post(
            Uri.parse(_endpoint),
            headers: {'apikey': _publishableKey, 'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      final decoded = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
      return (status: r.statusCode, body: decoded);
    } on SocketException catch (e) {
      throw GiftOffline(e);
    } on TimeoutException catch (e) {
      throw GiftOffline(e);
    } on http.ClientException catch (e) {
      throw GiftOffline(e);
    } on FormatException catch (e) {
      throw GiftOffline(e);
    }
  }

  /// Downloads new media, writes content.json, removes files no longer used.
  Future<Content> _store(Map<String, dynamic> remote, void Function(double)? onProgress) async {
    await _media.create(recursive: true);

    final downloads = <(String file, String url)>[
      for (final m in (remote['memories'] as List).cast<Map<String, dynamic>>())
        if (m['url'] is String) (m['file'] as String, m['url'] as String),
      if (remote['song'] case {'file': final String f, 'url': final String u}) (f, u),
    ];
    final missing = [
      for (final d in downloads)
        if (!File('${_media.path}/${d.$1}').existsSync()) d,
    ];

    var done = 0;
    onProgress?.call(missing.isEmpty ? 1 : 0);
    // A few at a time: quick on Wi-Fi, gentle on a phone connection.
    for (var i = 0; i < missing.length; i += 4) {
      await Future.wait(missing.skip(i).take(4).map((d) async {
        await _download(d.$2, File('${_media.path}/${d.$1}'));
        done++;
        onProgress?.call(done / missing.length);
      }));
    }

    final local = Map<String, dynamic>.of(remote)
      ..['song'] = (remote['song'] as Map?)?['file']
      ..['memories'] = [
        for (final m in (remote['memories'] as List).cast<Map<String, dynamic>>()) Map.of(m)..remove('url'),
      ];
    final tmp = File('${_contentFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(local), flush: true);
    await tmp.rename(_contentFile.path);

    final keep = {for (final d in downloads) d.$1};
    await for (final f in _media.list()) {
      final name = f.uri.pathSegments.last;
      if (f is File && !keep.contains(name)) await f.delete().catchError((_) => f);
    }

    return Content.fromJson(local, mediaDir: _media.path);
  }

  Future<void> _download(String url, File target) async {
    final tmp = File('${target.path}.part');
    try {
      final req = await _http.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 30));
      if (req.statusCode != 200) throw GiftOffline('download HTTP ${req.statusCode}');
      final sink = tmp.openWrite();
      await req.stream.pipe(sink);
      await tmp.rename(target.path);
    } on SocketException catch (e) {
      throw GiftOffline(e);
    } on TimeoutException catch (e) {
      throw GiftOffline(e);
    } on http.ClientException catch (e) {
      throw GiftOffline(e);
    }
  }
}

/// Null in tests and in bundled-only builds; set in main().
final giftRemoteProvider = Provider<GiftRemote?>((ref) => null);

/// Quietly looks for edits made in the Studio since the last download.
Future<void> refreshGift(WidgetRef ref) async {
  final remote = ref.read(giftRemoteProvider);
  final current = ref.read(contentProvider);
  if (remote == null || !current.isRemote) return;
  try {
    final result = await remote.open(current.unlockDate, current: current);
    if (result case Opened(:final content) when content.version != current.version) {
      ref.read(contentStoreProvider.notifier).replace(content);
    }
  } catch (e) {
    debugPrint('Gift refresh skipped: $e');
  }
}
