import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The controls that draw only a glyph on a touch area that stays
/// transparent: they answer on 48 by 48, but what is seen of them is
/// smaller. `AppIconButton` draws an icon of 24, and `InfoTip` a round mark
/// of 26.
///
/// Whether they must show a surface of 48 is still to be decided (AC-R8).
/// Until then [undersizedControls] measures only the touch area of their
/// own button; any control inside it or in what it opens, like the
/// explanation of `InfoTip`, is measured in full. Taking one out of this
/// set makes it measure what the control draws, like every other control.
const iconOnlyControls = <Type>{AppIconButton, InfoTip};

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
/// nothing. The controls in [iconOnly] are measured by their touch area
/// alone.
List<String> undersizedControls(
  WidgetTester tester, {
  double minimum = AppSizes.touchTarget,
  Set<Type> iconOnly = iconOnlyControls,
}) => [
  for (final element in find.byType(Pressable).evaluate())
    for (final (part, size) in [
      ('touch area', _rectOf(element).size),
      if (!_isIconOnly(element, iconOnly)) ('surface', _surface(element).size),
    ])
      if (size.width < minimum - _rounding || size.height < minimum - _rounding)
        '${(element.widget as Pressable).semanticLabel} $part: $size',
];

/// What a size may lose to rounding, after the scales of a layout.
const _rounding = 0.01;

/// Whether [control] is the button of one of the [iconOnly] controls
/// itself.
///
/// What such a control shows in an overlay, like the open explanation of
/// `InfoTip`, belongs to it in the tree of widgets but is drawn elsewhere:
/// only a control drawn inside its box is its button.
bool _isIconOnly(Element control, Set<Type> iconOnly) {
  Element? owner;
  control.visitAncestorElements((ancestor) {
    if (iconOnly.contains(ancestor.widget.runtimeType)) owner = ancestor;
    return owner == null && ancestor.widget is! Pressable;
  });
  final box = owner?.findRenderObject();
  for (
    var node = control.findRenderObject();
    node != null;
    node = node.parent
  ) {
    if (identical(node, box)) return true;
  }
  return false;
}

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
