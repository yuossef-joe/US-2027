/// All route paths in one place.
abstract final class Routes {
  static const home = '/';
  static const lock = '/lock';
  static const soon = '/soon';
  static const memory = '/sky/memory'; // + '/:index'

  static String memoryAt(int index) => '$memory/$index';
}

/// The story, in order. Each chapter unlocks the next.
enum Chapter {
  sky('/sky', 'I', 'Our Sky'),
  story('/story', 'II', '2026, Month by Month'),
  quiz('/quiz', 'III', 'How Well Do You Know Us?'),
  wishes('/wishes', 'IV', 'The Wish Jar'),
  countdown('/countdown', 'V', 'Countdown'),
  midnight('/midnight', 'VI', 'Midnight'),
  keepsake('/keepsake', '✦', 'Our Keepsake');

  const Chapter(this.route, this.numeral, this.title);

  final String route;
  final String numeral;
  final String title;

  Chapter? get next => index + 1 < Chapter.values.length ? Chapter.values[index + 1] : null;
  Chapter? get previous => index > 0 ? Chapter.values[index - 1] : null;
}
