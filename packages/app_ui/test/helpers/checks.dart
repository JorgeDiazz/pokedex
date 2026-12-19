import 'package:app_ui/app_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The least contrast between a text and what is behind it (AC-U4, AC-R8).
const minimumContrast = 4.5;

/// One line per type of [palette] whose text does not keep [minimum]
/// against the color it sits on.
List<String> lowContrast(
  AppTypePalette palette, {
  double minimum = minimumContrast,
}) => [
  for (final type in AppType.values) ...[
    if (contrastRatio(palette[type].onAccent, palette[type].accent) < minimum)
      'the text over the accent of ${type.name}',
    if (contrastRatio(palette[type].onField, palette[type].field) < minimum)
      'the text over the field of ${type.name}',
  ],
];

/// The sizes of the [styles] that are under [minimum], or that have no
/// size at all.
List<double?> smallText(Iterable<TextStyle?> styles, double minimum) => [
  for (final style in styles)
    if ((style?.fontSize ?? 0) < minimum) style?.fontSize,
];
