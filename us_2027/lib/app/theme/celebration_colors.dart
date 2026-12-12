import 'package:material_ui/material_ui.dart';

/// "Champagne at midnight" palette. Widgets read colours from here,
/// never from hardcoded literals.
@immutable
class CelebrationColors extends ThemeExtension<CelebrationColors> {
  const CelebrationColors({
    required this.midnight,
    required this.ink,
    required this.champagne,
    required this.rose,
    required this.pearl,
    required this.mist,
    required this.paper,
  });

  static const standard = CelebrationColors(
    midnight: Color(0xFF0B0E1A),
    ink: Color(0xFF151A2E),
    champagne: Color(0xFFE8C987),
    rose: Color(0xFFF2A7B5),
    pearl: Color(0xFFF5F1EA),
    mist: Color(0xFF8A90A8),
    paper: Color(0xFFFBF7EF),
  );

  /// Dim layer behind overlays (midnight at 85%).
  static const barrier = Color(0xD90B0E1A);

  /// Background.
  final Color midnight;

  /// Cards and surfaces.
  final Color ink;

  /// Primary: numbers, star glow, highlights.
  final Color champagne;

  /// Hearts and calls to action.
  final Color rose;

  /// Body text on dark.
  final Color pearl;

  /// Secondary text.
  final Color mist;

  /// Polaroid frames and the letter.
  final Color paper;

  @override
  CelebrationColors copyWith({
    Color? midnight,
    Color? ink,
    Color? champagne,
    Color? rose,
    Color? pearl,
    Color? mist,
    Color? paper,
  }) =>
      CelebrationColors(
        midnight: midnight ?? this.midnight,
        ink: ink ?? this.ink,
        champagne: champagne ?? this.champagne,
        rose: rose ?? this.rose,
        pearl: pearl ?? this.pearl,
        mist: mist ?? this.mist,
        paper: paper ?? this.paper,
      );

  @override
  CelebrationColors lerp(CelebrationColors? other, double t) {
    if (other == null) return this;
    return CelebrationColors(
      midnight: Color.lerp(midnight, other.midnight, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      champagne: Color.lerp(champagne, other.champagne, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
      pearl: Color.lerp(pearl, other.pearl, t)!,
      mist: Color.lerp(mist, other.mist, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
    );
  }
}

extension CelebrationTheme on BuildContext {
  CelebrationColors get colors => Theme.of(this).extension<CelebrationColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}
