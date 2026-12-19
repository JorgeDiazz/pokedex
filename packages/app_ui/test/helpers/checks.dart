import 'package:app_ui/app_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// One line per text on screen that is drawn smaller than the least size of
/// its pane: 12 px, or 11 px in a compact one (AC-R8).
///
/// It measures what is drawn: the size of each run of text, times the text
/// scaler and every scale above it, like the one of a text that shrinks to
/// its width.
List<String> smallDrawnText(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    if (element.renderObject case final RenderParagraph paragraph)
      for (final (text, size) in _runsOf(paragraph.text))
        if (_drawnSize(paragraph, size) case final drawn
            when drawn < _leastSizeAt(element) - _rounding)
          '"$text" is drawn at ${drawn.toStringAsFixed(1)} px',
];

/// What a size may lose to rounding, after the scales of a layout.
const _rounding = 0.01;

double _leastSizeAt(Element element) =>
    element.getInheritedWidgetOfExactType<AppDensity>()?.compact ?? false
    ? AppTextStyles.compactMinimumSize
    : AppTextStyles.minimumSize;

/// [size] times the text scaler and the height of a unit square under every
/// transform above [paragraph]. A scale of the depth axis, which never
/// changes, does not hide a scale of the plane.
double _drawnSize(RenderParagraph paragraph, double size) =>
    paragraph.textScaler.scale(size) *
    MatrixUtils.transformRect(
      paragraph.getTransformTo(null),
      const Rect.fromLTWH(0, 0, 1, 1),
    ).height;

/// Every run of text in [span] with the size it gets, inherited from the
/// spans over it when it has none.
List<(String, double)> _runsOf(InlineSpan span, [double inherited = 14]) {
  final size = span.style?.fontSize ?? inherited;
  return [
    if (span case TextSpan(:final text?) when text.trim().isNotEmpty)
      (text, size),
    if (span case TextSpan(:final children?))
      for (final child in children) ..._runsOf(child, size),
  ];
}
