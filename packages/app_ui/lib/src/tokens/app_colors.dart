import 'package:material_ui/material_ui.dart';

/// The neutral colors of the interface, one set per theme.
///
/// Surfaces, text and lines are neutral. The only hue of the app is the one
/// of a type, and it lives in `AppTypePalette` (AC-U4).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Creates a set of neutral colors.
  const new({
    required this.paper,
    required this.paperDim,
    required this.paperDeep,
    required this.rule,
    required this.ink,
    required this.inkSoft,
  });

  /// The neutral colors of the light theme.
  static const light = AppColors(
    paper: Color(0xFFF4F6F4),
    paperDim: Color(0xFFE8ECE8),
    paperDeep: Color(0xFFD9DFD9),
    rule: Color(0xFFCCD3CC),
    ink: Color(0xFF141A15),
    inkSoft: Color(0xFF4A534C),
  );

  /// The neutral colors of the dark theme.
  static const dark = AppColors(
    paper: Color(0xFF0F110F),
    paperDim: Color(0xFF1A1D1A),
    paperDeep: Color(0xFF272B27),
    rule: Color(0xFF2D322E),
    ink: Color(0xFFE1E6E2),
    inkSoft: Color(0xFFA6AFA8),
  );

  /// The colors of the theme of [context].
  ///
  /// A theme that does not carry them gets the set of its brightness, so a
  /// component never fails for being under a foreign theme.
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// The page: the background of every screen.
  final Color paper;

  /// One step from [paper]: a hovered row, a placeholder, a field that has
  /// no type color yet.
  final Color paperDim;

  /// Two steps from [paper]: a pressed row, the track of a bar, the far end
  /// of the pulse of a placeholder.
  final Color paperDeep;

  /// Hairlines and grid lines. Decorative: it never carries information.
  final Color rule;

  /// Text, icons, thick rules and filled controls.
  final Color ink;

  /// Secondary text: numbers, labels and explanations.
  final Color inkSoft;

  @override
  AppColors copyWith({
    Color? paper,
    Color? paperDim,
    Color? paperDeep,
    Color? rule,
    Color? ink,
    Color? inkSoft,
  }) => AppColors(
    paper: paper ?? this.paper,
    paperDim: paperDim ?? this.paperDim,
    paperDeep: paperDeep ?? this.paperDeep,
    rule: rule ?? this.rule,
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      paper: Color.lerp(paper, other.paper, t) ?? paper,
      paperDim: Color.lerp(paperDim, other.paperDim, t) ?? paperDim,
      paperDeep: Color.lerp(paperDeep, other.paperDeep, t) ?? paperDeep,
      rule: Color.lerp(rule, other.rule, t) ?? rule,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t) ?? inkSoft,
    );
  }
}

/// The neutral steps of the design as opacities of a color, for a surface
/// that has to work on any ground: on the paper, on the field of a type and
/// in both themes.
///
/// Over the paper, with the ink, they give about [AppColors.paperDim],
/// [AppColors.paperDeep] and [AppColors.rule].
abstract final class AppOpacity {
  /// One step from the ground: a surface at rest.
  static const double surface = 0.06;

  /// Two steps from the ground: a surface under the pointer or pressed.
  static const double surfaceActive = 0.12;

  /// A hairline around a surface.
  static const double rule = 0.2;
}

/// The contrast ratio between [a] and [b], from 1 to 21, as WCAG 2 defines
/// it.
///
/// Text needs 4.5 against what is behind it (AC-U4, AC-R8).
double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final (lighter, darker) = first > second ? (first, second) : (second, first);
  return (lighter + 0.05) / (darker + 0.05);
}
