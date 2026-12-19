import 'dart:math' as math;

import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// One line of text that shrinks to the width it gets instead of wrapping,
/// overflowing or being cut.
///
/// Display names use it: a long name, a narrow pane or the text of the
/// system at 200 % make it smaller, never unreadable by truncation (AC-R8).
/// It never shrinks the text under the least size of the type scale, 12 px
/// or 11 px in a compact pane: a text that does not fit at that size wraps
/// onto more lines at it instead.
class FitText extends StatelessWidget {
  /// Shows [text] in [style], on one line that fits the width.
  const new(
    this.text, {
    required this.style,
    this.alignment = AlignmentDirectional.centerStart,
    this.textScaler,
    super.key,
  });

  /// The text to show.
  final String text;

  /// The style of the text at its full size.
  final TextStyle style;

  /// Where the text sits when it is narrower than the width.
  final AlignmentGeometry alignment;

  /// The scaler of the text. Defaults to the one of the system.
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) {
    final least = AppDensity.isCompact(context)
        ? AppTextStyles.compactMinimumSize
        : AppTextStyles.minimumSize;
    final full = (textScaler ?? MediaQuery.textScalerOf(context)).scale(
      style.fontSize ?? least,
    );
    return _ShrinkToFit(
      alignment: alignment,
      leastScale: math.min(1, least / full),
      child: Text(text, style: style, textScaler: textScaler),
    );
  }
}

/// Scales its child down to the box it gets, as a `FittedBox` does, but
/// never under [leastScale]: there it lays the child out narrower, so that
/// a text wraps.
class _ShrinkToFit extends SingleChildRenderObjectWidget {
  const new({required this.alignment, required this.leastScale, super.child});

  final AlignmentGeometry alignment;
  final double leastScale;

  @override
  _RenderShrinkToFit createRenderObject(BuildContext context) =>
      _RenderShrinkToFit(
        alignment.resolve(Directionality.of(context)),
        leastScale,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderShrinkToFit renderObject,
  ) => renderObject
    ..alignment = alignment.resolve(Directionality.of(context))
    ..leastScale = leastScale;
}

class _RenderShrinkToFit extends RenderProxyBox {
  new(this._alignment, this._leastScale);

  Alignment _alignment;
  Alignment get alignment => _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  double _leastScale;
  double get leastScale => _leastScale;
  set leastScale(double value) {
    if (value == _leastScale) return;
    _leastScale = value;
    markNeedsLayout();
  }

  Matrix4 _transform = Matrix4.identity();

  /// The scale of the child in [constraints] and the size it takes, laid
  /// out by [layout].
  (double, Size) _fit(
    BoxConstraints constraints,
    Size Function(BoxConstraints constraints) layout,
  ) {
    final natural = layout(const BoxConstraints());
    final scale = [
      1.0,
      constraints.maxWidth / natural.width,
      constraints.maxHeight / natural.height,
    ].where((scale) => !scale.isNaN).reduce(math.min);
    if (scale >= _leastScale) return (scale, natural);
    return (
      _leastScale,
      layout(BoxConstraints(maxWidth: constraints.maxWidth / _leastScale)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final (scale, size) = _fit(constraints, child.getDryLayout);
    return constraints.constrain(size * scale);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final (scale, childSize) = _fit(constraints, (constraints) {
      child.layout(constraints, parentUsesSize: true);
      return child.size;
    });
    size = constraints.constrain(childSize * scale);
    final offset = _alignment
        .inscribe(childSize * scale, Offset.zero & size)
        .topLeft;
    _transform = Matrix4.translationValues(offset.dx, offset.dy, 0)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);
}
