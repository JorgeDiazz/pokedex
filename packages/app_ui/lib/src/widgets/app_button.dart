import 'dart:math' as math;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/app_icon.dart';
import 'package:app_ui/src/widgets/pressable.dart';
import 'package:material_ui/material_ui.dart';

/// The two looks of an [AppButton].
enum AppButtonVariant {
  /// A block of ink: the one action of a state.
  filled,

  /// An outline of ink: the retry of a list footer.
  outlined,
}

/// A button with a label, in the display face and in capitals.
///
/// While [busy] it shows a spinner in place of its label, keeps its size
/// and does not answer.
class AppButton extends StatelessWidget {
  /// Creates a button that says [label] and calls [onPressed].
  const new({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.busy = false,
    this.focusNode,
    super.key,
  });

  /// What the button says.
  final String label;

  /// Called when the button is pressed. With `null` it is disabled.
  final VoidCallback? onPressed;

  /// The look of the button.
  final AppButtonVariant variant;

  /// Whether what the button started is still going.
  final bool busy;

  /// The focus node of the button, to move the focus to it from outside.
  final FocusNode? focusNode;

  static const _minWidth = 148.0;
  static const _pressedScale = 0.97;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final filled = variant == AppButtonVariant.filled;
    final disabled = onPressed == null;
    final ink = disabled ? colors.inkSoft : colors.ink;
    final foreground = filled ? colors.paper : ink;
    return Pressable(
      onPressed: busy ? null : onPressed,
      semanticLabel: label,
      focusNode: focusNode,
      builder: (context, states) => PressScale(
        pressed: states.contains(WidgetState.pressed),
        scale: _pressedScale,
        child: Container(
          constraints: BoxConstraints(minWidth: filled ? _minWidth : 0),
          padding: EdgeInsets.symmetric(
            horizontal: filled
                ? AppSpacing.s20 + AppSpacing.s2
                : AppSpacing.s16,
            vertical: AppSpacing.s8,
          ),
          decoration: BoxDecoration(
            color: filled ? ink : null,
            border: filled
                ? null
                : Border.all(color: ink, width: AppSizes.stroke),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility.maintain(
                visible: !busy,
                child: Text(
                  label.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: (filled ? text.button : text.buttonSmall).copyWith(
                    color: foreground,
                  ),
                ),
              ),
              if (busy) BusySpinner(color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button that is only an icon, on a circle of 48 that is always seen.
///
/// The circle is a neutral surface with a hairline around it, made from the
/// color of the icon, so it shows on the paper and on the field of a type in
/// both themes (AC-R8). It deepens under the pointer and while pressed.
/// While [busy] the icon turns, unless the system asked for less motion.
class AppIconButton extends StatelessWidget {
  /// Creates a button that shows [icon] and calls [onPressed].
  const new({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.busy = false,
    this.color,
    this.focusNode,
    super.key,
  });

  /// The icon of the button.
  final AppIcons icon;

  /// What a screen reader says of the button.
  final String semanticLabel;

  /// Called when the button is pressed. With `null` it is disabled.
  final VoidCallback? onPressed;

  /// Whether what the button started is still going.
  final bool busy;

  /// The color of the icon. Defaults to the ink of the theme.
  final Color? color;

  /// The focus node of the button, to move the focus to it from outside.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(context);
    final ink = color ?? colors.ink;
    final glyph = AppIcon(icon, color: ink);
    return Pressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      ringColor: color,
      circular: true,
      builder: (context, states) => AnimatedContainer(
        duration: motion.fast,
        width: AppSizes.touchTarget,
        height: AppSizes.touchTarget,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: ink.withValues(
            alpha:
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed)
                ? AppOpacity.surfaceActive
                : AppOpacity.surface,
          ),
          shape: CircleBorder(
            side: BorderSide(color: ink.withValues(alpha: AppOpacity.rule)),
          ),
        ),
        child: busy && !motion.reduced ? _Turning(child: glyph) : glyph,
      ),
    );
  }
}

/// Turns its child without end: one turn takes as long as a pulse.
class _Turning extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_Turning> createState() => _TurningState();
}

class _TurningState extends State<_Turning>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard.pulse,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _controller, child: widget.child);
}

/// The spinner of a busy button: a square with one side open, which turns
/// in eight steps.
///
/// It is a loader, so it keeps turning under reduced motion (AC-M4).
class BusySpinner extends StatefulWidget {
  /// Creates a spinner drawn in [color].
  const new({required this.color, super.key});

  /// The color of the spinner.
  final Color color;

  @override
  State<BusySpinner> createState() => _BusySpinnerState();
}

class _BusySpinnerState extends State<BusySpinner>
    with SingleTickerProviderStateMixin {
  static const _steps = 8;
  static const _side = 16.0;
  static const _line = 3.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.spin,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.rotate(
      angle: (_controller.value * _steps).floor() / _steps * 2 * math.pi,
      child: child,
    ),
    child: CustomPaint(
      size: const Size.square(_side),
      painter: _SpinnerPainter(widget.color, _line),
    ),
  );
}

class _SpinnerPainter extends CustomPainter {
  const new(this._color, this._line);

  final Color _color;
  final double _line;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(_line / 2);
    canvas.drawPath(
      Path()
        ..moveTo(box.right, box.top)
        ..lineTo(box.left, box.top)
        ..lineTo(box.left, box.bottom)
        ..lineTo(box.right, box.bottom),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _line
        ..strokeCap = StrokeCap.square
        ..color = _color,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter oldDelegate) =>
      oldDelegate._color != _color || oldDelegate._line != _line;
}
