import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// One line per control on screen whose touch area, or the surface that it
/// draws, is smaller than [minimum] on either side (AC-R8, G-U10).
///
/// Both are measured on the screen, after every scale above the control: a
/// control inside something that shrinks to fit shrinks with it.
///
/// The surface is the largest fill or outline that the control paints; a
/// transparent fill is not seen, so it does not count. An option with no
/// surface of its own, like one of a segmented switch, is seen as its share
/// of the outline around it. A control that draws neither has a surface of
/// nothing.
List<String> undersizedControls(
  WidgetTester tester, {
  double minimum = AppSizes.touchTarget,
}) => [
  for (final element in find.byType(Pressable).evaluate())
    for (final (part, size) in [
      ('touch area', _rectOf(element).size),
      ('surface', _surface(element).size),
    ])
      if (size.width < minimum - _rounding || size.height < minimum - _rounding)
        '${(element.widget as Pressable).semanticLabel} $part: $size',
];

/// What a size may lose to rounding, after the scales of a layout.
const _rounding = 0.01;

/// The box that [control] is seen as, in the coordinates of the screen.
Rect _surface(Element control) {
  final painted = <Rect>[];
  void visit(Element element) {
    if (element.widget is Pressable && element != control) return;
    if (_paints(element.widget)) painted.add(_rectOf(element));
    element.visitChildren(visit);
  }

  visit(control);
  if (painted.isNotEmpty) {
    return painted.reduce(
      (largest, rect) => _area(rect) > _area(largest) ? rect : largest,
    );
  }
  Rect? outline;
  control.visitAncestorElements((ancestor) {
    if (_outlines(ancestor.widget)) outline = _rectOf(ancestor);
    return outline == null;
  });
  return outline?.intersect(_rectOf(control)) ?? Rect.zero;
}

/// Whether [widget] paints a fill that is seen, or an outline.
bool _paints(Widget widget) => switch (widget) {
  ColoredBox(:final color) => color.a > 0,
  DecoratedBox(decoration: BoxDecoration(:final color, :final gradient)) =>
    (color?.a ?? 0) > 0 || gradient != null || _outlines(widget),
  DecoratedBox(decoration: ShapeDecoration(:final color, :final shape)) =>
    (color?.a ?? 0) > 0 ||
        (shape is OutlinedBorder && shape.side.style != BorderStyle.none),
  _ => false,
};

bool _outlines(Widget widget) =>
    widget is DecoratedBox &&
    widget.decoration is BoxDecoration &&
    (widget.decoration as BoxDecoration).border != null;

double _area(Rect rect) => rect.width * rect.height;

Rect _rectOf(Element element) {
  final box = element.findRenderObject()! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// One line per text of [texts] that the box of [control] overlaps.
List<String> textsUnder(WidgetTester tester, Finder control, Finder texts) {
  final box = tester.getRect(control);
  return [
    for (final element in texts.evaluate())
      if (_rectOf(element).intersect(box) case final overlap
          when overlap.width > _rounding && overlap.height > _rounding)
        '${(element.widget as RichText).text.toPlainText()}: $overlap',
  ];
}

/// One line per pair of the [texts] that overlap each other.
List<String> overlappingTexts(Finder texts) {
  final placed = [
    for (final element in texts.evaluate())
      ((element.widget as RichText).text.toPlainText(), _rectOf(element)),
  ];
  return [
    for (final (index, (text, rect)) in placed.indexed)
      for (final (other, otherRect) in placed.skip(index + 1))
        if (rect.intersect(otherRect) case final overlap
            when overlap.width > _rounding && overlap.height > _rounding)
          '$text and $other',
  ];
}
