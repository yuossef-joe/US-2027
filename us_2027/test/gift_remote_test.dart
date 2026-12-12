import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:us_2027/data/content.dart';
import 'package:us_2027/data/gift_remote.dart';

Map<String, dynamic> _gift({String version = 'v1', List<String> photos = const ['a.webp', 'b.webp']}) => {
      'version': version,
      'herName': 'Mira',
      'hisName': 'Sam',
      'unlockDate': '2024-06-21',
      'unlockHint': 'When did everything begin?',
      'midnight': 'afterChapters',
      'countdownSeconds': 15,
      'letter': 'Dear Mira',
      'signature': 'Forever yours',
      'song': {'file': 'song.mp3', 'url': 'https://files.test/song.mp3'},
      'monthHeadlines': {'1': 'January'},
      'memories': [
        for (final (i, p) in photos.indexed)
          {'file': p, 'url': 'https://files.test/$p', 'date': '2024-0${i + 1}-01', 'title': p, 'caption': '', 'place': '', 'hero': true, 'scratch': false},
      ],
      'quiz': [
        {'q': 'Where?', 'options': ['Here', 'There'], 'answer': 0, 'rewardPhoto': photos.first},
      ],
      'hisWishes': ['Sea'],
    };

void main() {
  late Directory root;
  late List<String> calls;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('gift_test');
    calls = [];
  });
  tearDown(() => root.delete(recursive: true));

  GiftRemote remoteWith(Map<String, dynamic> gift) => GiftRemote(
        root: root,
        client: MockClient((req) async {
          calls.add(req.url.toString());
          if (req.url.host == 'files.test') return http.Response('bytes of ${req.url.path}', 200);
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(req.headers['apikey'], startsWith('sb_publishable_'));
          if (body['action'] == 'hello') return http.Response(jsonEncode({'herName': 'Mira', 'unlockHint': 'Hint'}), 200);
          if (body['unlockDate'] != '2024-06-21') return http.Response('{"error":"wrong_date"}', 403);
          if (body['knownVersion'] == gift['version']) return http.Response(jsonEncode({'unchanged': true}), 200);
          return http.Response(jsonEncode(gift), 200);
        }),
      );

  test('wrong date is refused without downloading anything', () async {
    final r = await remoteWith(_gift()).open(DateTime(2024, 6, 22));
    expect(r, isA<WrongDate>());
    expect(await remoteWith(_gift()).loadCached(), isNull);
  });

  test('right date downloads photos and song, then works from the cache', () async {
    final progress = <double>[];
    final r = await remoteWith(_gift()).open(DateTime(2024, 6, 21), onProgress: progress.add);
    final content = (r as Opened).content;

    expect(content.isRemote, isTrue);
    expect(content.herName, 'Mira');
    expect(content.midnightMode, MidnightMode.afterChapters);
    expect(content.memories.first.asset, '${root.path}/media/a.webp');
    expect(File(content.memories.first.asset).readAsStringSync(), 'bytes of /a.webp');
    expect(content.song, '${root.path}/media/song.mp3');
    expect(content.quiz.single.rewardAsset, '${root.path}/media/a.webp');
    expect(progress.last, 1);

    final cached = await remoteWith(_gift()).loadCached();
    expect(cached?.version, 'v1');
    expect(cached?.memories.length, 2);
    expect(cached?.unlockDate, DateTime(2024, 6, 21));
  });

  test('same version: nothing is downloaded again', () async {
    final first = (await remoteWith(_gift()).open(DateTime(2024, 6, 21)) as Opened).content;
    calls.clear();
    final again = await remoteWith(_gift()).open(DateTime(2024, 6, 21), current: first);
    expect((again as Opened).content, same(first));
    expect(calls.where((u) => u.contains('files.test')), isEmpty);
  });

  test('new version: only new photos download, removed ones are deleted', () async {
    final first = (await remoteWith(_gift()).open(DateTime(2024, 6, 21)) as Opened).content;
    calls.clear();
    final next = await remoteWith(_gift(version: 'v2', photos: ['b.webp', 'c.webp']))
        .open(DateTime(2024, 6, 21), current: first);
    expect((next as Opened).content.version, 'v2');
    expect(calls.where((u) => u.contains('files.test')), ['https://files.test/c.webp']);
    expect(File('${root.path}/media/a.webp').existsSync(), isFalse);
    expect(File('${root.path}/media/c.webp').existsSync(), isTrue);
  });

  test('no connection is reported as offline', () async {
    final remote = GiftRemote(root: root, client: MockClient((_) => throw const SocketException('down')));
    expect(() => remote.open(DateTime(2024, 6, 21)), throwsA(isA<GiftOffline>()));
  });
}
