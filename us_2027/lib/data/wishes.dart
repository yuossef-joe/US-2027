import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'content.dart';
import 'progress.dart';

class Wish {
  const Wish({required this.text, required this.fromHer});

  factory Wish.fromJson(Map<String, dynamic> j) => Wish(text: j['text'] as String, fromHer: j['fromHer'] as bool);

  final String text;
  final bool fromHer;

  Map<String, dynamic> toJson() => {'text': text, 'fromHer': fromHer};
}

/// His wishes come from the content file; hers are saved on the phone.
/// The jar stays sealed until [Moments.capsuleOpens].
class WishesNotifier extends Notifier<List<Wish>> {
  static const _key = 'herWishes';
  static const maxHers = 3;

  @override
  List<Wish> build() {
    final his = ref.watch(contentProvider).hisWishes.map((t) => Wish(text: t, fromHer: false));
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    final hers = raw == null
        ? const <Wish>[]
        : (jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(Wish.fromJson);
    return [...his, ...hers];
  }

  int get hersCount => state.where((w) => w.fromHer).length;

  Future<void> add(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || hersCount >= maxHers) return;
    state = [...state, Wish(text: trimmed, fromHer: true)];
    final hers = state.where((w) => w.fromHer).map((w) => w.toJson()).toList();
    await ref.read(sharedPrefsProvider).setString(_key, jsonEncode(hers));
  }
}

final wishesProvider = NotifierProvider<WishesNotifier, List<Wish>>(WishesNotifier.new);
