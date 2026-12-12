import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/progress.dart';

/// The key moments of the celebration, in the phone's local time.
abstract final class Moments {
  static final DateTime eve = DateTime(2026, 12, 31);
  static final DateTime midnight = DateTime(2027, 1, 1);
  static final DateTime capsuleOpens = DateTime(2028, 1, 1);
}

enum Phase {
  /// Before Dec 31: chapters I–IV only.
  teaser,

  /// Dec 31: the countdown is open.
  eve,

  /// Jan 1 onwards: midnight and the keepsake are open.
  newYear,
}

/// The app's single source of "now".
///
/// Two ways to move time:
/// * Rehearsal: `--dart-define=FAKE_NOW=2026-12-31T23:59:40` starts the
///   clock at that moment and lets it tick normally.
/// * Story mode ("midnight": "afterChapters" in memories.json):
///   [scheduleMidnightIn] makes "midnight" happen a few seconds after she
///   finishes the wish jar, whatever the real date is. The moment is saved,
///   so reopening the app later continues from after midnight.
class Clock {
  Clock([this._offset = Duration.zero, this._prefs]) : _midnightAt = _readScheduled(_prefs);

  factory Clock.fromEnvironment([SharedPreferences? prefs]) {
    const fake = String.fromEnvironment('FAKE_NOW');
    final start = DateTime.tryParse(fake);
    return Clock(start == null ? Duration.zero : start.difference(DateTime.now()), prefs);
  }

  static const _key = 'midnightAt';

  final Duration _offset;
  final SharedPreferences? _prefs;

  /// Real wall-clock moment that counts as 00:00 on 1 Jan 2027, if scheduled.
  DateTime? _midnightAt;

  static DateTime? _readScheduled(SharedPreferences? prefs) {
    final raw = prefs?.getString(_key);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  bool get midnightScheduled => _midnightAt != null;

  DateTime now() {
    final real = DateTime.now();
    final at = _midnightAt;
    if (at != null) return Moments.midnight.add(real.difference(at));
    return real.add(_offset);
  }

  Phase get phase => phaseAt(now());

  /// Story mode: midnight arrives [lead] from now. Ignored once scheduled,
  /// or if real New Year's Eve / New Year has already come.
  void scheduleMidnightIn(Duration lead) {
    if (_midnightAt != null || phase != Phase.teaser) return;
    final at = DateTime.now().add(lead);
    _midnightAt = at;
    _prefs?.setString(_key, at.toIso8601String());
  }

  static Phase phaseAt(DateTime t) {
    if (t.isBefore(Moments.eve)) return Phase.teaser;
    if (t.isBefore(Moments.midnight)) return Phase.eve;
    return Phase.newYear;
  }
}

final clockProvider = Provider<Clock>((ref) => Clock.fromEnvironment(ref.watch(sharedPrefsProvider)));
