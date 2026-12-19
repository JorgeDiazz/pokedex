import 'package:material_ui/material_ui.dart';

/// The 18 types the palette has colors for.
///
/// The names are the ones PokéAPI gives the types, so the app finds the
/// value of a type of its domain with `AppType.values.byName`.
enum AppType {
  /// The type `normal`.
  normal,

  /// The type `fire`.
  fire,

  /// The type `water`.
  water,

  /// The type `electric`.
  electric,

  /// The type `grass`.
  grass,

  /// The type `ice`.
  ice,

  /// The type `fighting`.
  fighting,

  /// The type `poison`.
  poison,

  /// The type `ground`.
  ground,

  /// The type `flying`.
  flying,

  /// The type `psychic`.
  psychic,

  /// The type `bug`.
  bug,

  /// The type `rock`.
  rock,

  /// The type `ghost`.
  ghost,

  /// The type `dragon`.
  dragon,

  /// The type `dark`.
  dark,

  /// The type `steel`.
  steel,

  /// The type `fairy`.
  fairy,
}

/// The colors of one type in one theme.
///
/// Text over a type color never uses a neutral role: it uses the text color
/// of that same pair, which keeps a contrast of 4.5 to 1 (AC-U4).
@immutable
class TypeColors {
  /// Creates the colors of a type.
  const new({
    required this.accent,
    required this.onAccent,
    required this.field,
    required this.onField,
  });

  /// Interpolates between the colors of two types, or of one type in two
  /// themes.
  new lerp(TypeColors a, TypeColors b, double t)
    : accent = Color.lerp(a.accent, b.accent, t) ?? a.accent,
      onAccent = Color.lerp(a.onAccent, b.onAccent, t) ?? a.onAccent,
      field = Color.lerp(a.field, b.field, t) ?? a.field,
      onField = Color.lerp(a.onField, b.onField, t) ?? a.onField;

  /// The bright color of the type: chips, bars, the marks of a row and the
  /// shape of the radar. It is the same in both themes.
  final Color accent;

  /// The color of text over [accent].
  final Color onAccent;

  /// The color of the poster field of a detail: bright in the light theme
  /// and deep in the dark one.
  final Color field;

  /// The color of text and icons over [field].
  final Color onField;

  @override
  bool operator ==(Object other) =>
      other is TypeColors &&
      other.accent == accent &&
      other.onAccent == onAccent &&
      other.field == field &&
      other.onField == onField;

  @override
  int get hashCode => Object.hash(accent, onAccent, field, onField);
}

/// The colors of the 18 types in one theme.
@immutable
class AppTypePalette extends ThemeExtension<AppTypePalette> {
  /// Creates a palette from the colors of each type, in the order of
  /// [AppType.values].
  const new(this._colors) : assert(_colors.length == 18, 'One entry per type');

  /// The palette of the light theme: ink over the bright color of the type.
  static final light = AppTypePalette([
    for (final bright in _bright)
      TypeColors(accent: bright, onAccent: _ink, field: bright, onField: _ink),
  ]);

  /// The palette of the dark theme: the field takes the deep color of the
  /// type, with light text over it.
  static final dark = AppTypePalette([
    for (final (index, bright) in _bright.indexed)
      TypeColors(
        accent: bright,
        onAccent: _ink,
        field: _deep[index],
        onField: _paleInk,
      ),
  ]);

  static const _ink = Color(0xFF141A15);
  static const _paleInk = Color(0xFFE1E6E2);

  static const _bright = [
    Color(0xFFBDBAA8),
    Color(0xFFFE8F5B),
    Color(0xFF6FB1FF),
    Color(0xFFF6CF3A),
    Color(0xFF7BD26B),
    Color(0xFF86DDE0),
    Color(0xFFF5787F),
    Color(0xFFC891EC),
    Color(0xFFDDB877),
    Color(0xFFA9BEF7),
    Color(0xFFFF86B0),
    Color(0xFFB5CC3F),
    Color(0xFFCDB86E),
    Color(0xFFA99AE6),
    Color(0xFF8FA0FF),
    Color(0xFFA8978D),
    Color(0xFF9DC1CE),
    Color(0xFFF7A8DC),
  ];

  static const _deep = [
    Color(0xFF55534A),
    Color(0xFF8C2F0A),
    Color(0xFF0E4A94),
    Color(0xFF6B5200),
    Color(0xFF1F6B24),
    Color(0xFF0F5F66),
    Color(0xFF8A1F2B),
    Color(0xFF5E2A86),
    Color(0xFF6E4A12),
    Color(0xFF2F4A9A),
    Color(0xFF8F1F4E),
    Color(0xFF4C5E0C),
    Color(0xFF5F5020),
    Color(0xFF43318F),
    Color(0xFF2B35A8),
    Color(0xFF3F342E),
    Color(0xFF2F5564),
    Color(0xFF8A2E6C),
  ];

  /// The palette of the theme of [context], or the one of its brightness
  /// when the theme carries none.
  static AppTypePalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppTypePalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  final List<TypeColors> _colors;

  /// The colors of [type].
  TypeColors operator [](AppType type) => _colors[type.index];

  @override
  AppTypePalette copyWith({List<TypeColors>? colors}) =>
      AppTypePalette(colors ?? _colors);

  @override
  AppTypePalette lerp(AppTypePalette? other, double t) {
    if (other == null) return this;
    return AppTypePalette([
      for (final type in AppType.values)
        TypeColors.lerp(this[type], other[type], t),
    ]);
  }
}
