import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

/// The icons of the design: lines of 2 px with square ends, drawn on a box
/// of 24.
enum AppIcons {
  /// An arrow to the left: back to the list.
  back,

  /// An arrow to the right: the selected row.
  forward,

  /// A check over a line: the detail of this row is saved.
  saved,

  /// An arrow that turns: refresh the list.
  refresh,

  /// Waves crossed out: there is no connection.
  offline,

  /// The mark of what is saved, crossed out: nothing is kept.
  unsaved;

  Path get _path => switch (this) {
    back =>
      Path()
        ..moveTo(20, 12)
        ..lineTo(5, 12)
        ..moveTo(11, 5)
        ..relativeLineTo(-7, 7)
        ..relativeLineTo(7, 7),
    forward =>
      Path()
        ..moveTo(4, 12)
        ..lineTo(19, 12)
        ..moveTo(13, 5)
        ..relativeLineTo(7, 7)
        ..relativeLineTo(-7, 7),
    saved =>
      Path()
        ..moveTo(5, 11)
        ..relativeLineTo(5, 5)
        ..relativeLineTo(9, -10)
        ..moveTo(4, 21)
        ..lineTo(20, 21),
    refresh =>
      Path()
        ..moveTo(20, 4)
        ..lineTo(20, 10)
        ..lineTo(14, 10)
        ..moveTo(19.4, 10)
        ..arcToPoint(
          const Offset(20, 13),
          radius: const Radius.circular(AppSizes.icon / 3),
          largeArc: true,
          clockwise: false,
        ),
    offline =>
      Path()
        ..moveTo(3, 9)
        ..relativeCubicTo(5, -5, 13, -5, 18, 0)
        ..moveTo(6.5, 12.5)
        ..relativeCubicTo(3, -3, 8, -3, 11, 0)
        ..moveTo(10, 16)
        ..relativeCubicTo(1.2, -1.2, 2.8, -1.2, 4, 0)
        ..moveTo(4, 3)
        ..relativeLineTo(16, 18),
    unsaved =>
      Path()
        ..moveTo(5, 11)
        ..relativeLineTo(5, 5)
        ..relativeLineTo(9, -10)
        ..moveTo(4, 21)
        ..lineTo(20, 21)
        ..moveTo(4, 3)
        ..relativeLineTo(16, 18),
  };
}

/// Draws one of the [AppIcons].
///
/// It is decoration: what it means is said by the label of the control or
/// of the text next to it.
class AppIcon extends StatelessWidget {
  /// Draws [icon] in a square of [size], in [color] or in the ink of the
  /// theme.
  const new(this.icon, {this.size = AppSizes.icon, this.color, super.key});

  /// The icon to draw.
  final AppIcons icon;

  /// The side of the square the icon fills.
  final double size;

  /// The color of the lines. Defaults to the ink of the theme.
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(icon, color ?? AppColors.of(context).ink),
    ),
  );
}

class _IconPainter extends CustomPainter {
  const new(this._icon, this._color);

  final AppIcons _icon;
  final Color _color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / AppSizes.icon;
    canvas
      ..scale(scale)
      ..drawPath(
        _icon._path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stroke
          ..strokeCap = StrokeCap.square
          ..color = _color,
      );
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) =>
      oldDelegate._icon != _icon || oldDelegate._color != _color;
}
