import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// Builds what a [Pressable] looks like in each of its [states].
typedef PressableBuilder = Widget Function(
  BuildContext context,
  Set<WidgetState> states,
);

/// The base of every control of the design: something that can be pressed
/// with a finger, a pointer or the keyboard.
///
/// Its touch area is never smaller than 48 by 48 (AC-R8, G-U10). What it
/// draws in that area is up to [builder]: the buttons, the options of a
/// switch and the rows fill or outline the whole area, but `AppIconButton`
/// draws an icon of 24 and `InfoTip` a round mark of 26 on an area that
/// stays transparent. Whether those two must show a surface of 48 is still
/// to be decided. It shows the focus ring only for the keyboard, at once,
/// and it tells screen readers that it is a button.
class Pressable extends StatefulWidget {
  /// Creates a control that calls [onPressed] and looks like what
  /// [builder] returns.
  const new({
    required this.builder,
    required this.onPressed,
    this.semanticLabel,
    this.selected,
    this.expanded,
    this.focusNode,
    this.autofocus = false,
    this.ringInside = false,
    this.ringColor,
    this.onHighlightChanged,
    super.key,
  });

  /// Builds the control for its current states: hovered, focused, pressed
  /// and disabled.
  final PressableBuilder builder;

  /// Called on a tap, a click, Enter or Space. With `null` the control is
  /// disabled.
  final VoidCallback? onPressed;

  /// What a screen reader says. It replaces the semantics of what
  /// [builder] returns.
  final String? semanticLabel;

  /// Whether the control is the chosen one of a group, for screen readers.
  final bool? selected;

  /// Whether what the control opens is open, for screen readers.
  final bool? expanded;

  /// The focus node of the control, to move the focus to it from outside.
  final FocusNode? focusNode;

  /// Whether the control takes the focus when it appears.
  final bool autofocus;

  /// Whether the focus ring is drawn inside the box instead of around it.
  /// For a control that touches its neighbors, like a row.
  final bool ringInside;

  /// The color of the focus ring. Defaults to the ink of the theme.
  final Color? ringColor;

  /// Called when the pointer enters or leaves, or the keyboard focus comes
  /// or goes: with `true` while either is on the control.
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() => widget.onPressed?.call();

  void _set({bool? hovered, bool? focused, bool? pressed}) {
    final wasHighlighted = _hovered || _focused;
    setState(() {
      _hovered = hovered ?? _hovered;
      _focused = focused ?? _focused;
      _pressed = pressed ?? _pressed;
    });
    final isHighlighted = _hovered || _focused;
    if (isHighlighted != wasHighlighted) {
      widget.onHighlightChanged?.call(isHighlighted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final states = {
      if (!_enabled) WidgetState.disabled,
      if (_enabled && _hovered) WidgetState.hovered,
      if (_enabled && _focused) WidgetState.focused,
      if (_enabled && _pressed) WidgetState.pressed,
    };
    // The focus semantics of the detector merge into this node. What the
    // builder draws does too, unless a label replaces it.
    return Semantics(
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      selected: widget.selected,
      expanded: widget.expanded,
      onTap: _enabled ? _activate : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (value) => _set(hovered: value),
        onShowFocusHighlight: (value) => _set(focused: value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _enabled ? (_) => _set(pressed: true) : null,
          onTapUp: _enabled ? (_) => _set(pressed: false) : null,
          onTapCancel: _enabled ? () => _set(pressed: false) : null,
          onTap: _enabled ? _activate : null,
          child: CustomPaint(
            foregroundPainter: states.contains(WidgetState.focused)
                ? _FocusRingPainter(
                    widget.ringColor ?? AppColors.of(context).ink,
                    inside: widget.ringInside,
                  )
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchTarget,
                minHeight: AppSizes.touchTarget,
              ),
              child: ExcludeSemantics(
                excluding: widget.semanticLabel != null,
                child: widget.builder(context, states),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  const new(this._color, {required this.inside});

  final Color _color;
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    const half = AppSizes.focusRing / 2;
    final gap = inside ? -half : AppSizes.focusGap + half;
    canvas.drawRect(
      (Offset.zero & size).inflate(gap),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.focusRing
        ..color = _color,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) =>
      oldDelegate._color != _color || oldDelegate.inside != inside;
}

/// Shrinks its child a little while [pressed] and lets it come back on a
/// spring.
///
/// Under reduced motion the child does not move: the change of tone of the
/// control is the only answer to the press (AC-M5).
class PressScale extends StatefulWidget {
  /// Scales [child] down to [scale] while [pressed].
  const new({
    required this.pressed,
    required this.scale,
    required this.child,
    super.key,
  });

  /// Whether the control is pressed right now.
  final bool pressed;

  /// The scale of the child while pressed, like 0.98.
  final double scale;

  /// What shrinks.
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void didUpdateWidget(PressScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressed == oldWidget.pressed) return;
    final motion = AppMotion.of(context);
    if (motion.reduced) {
      _controller.value = 0;
    } else if (widget.pressed) {
      _controller.animateTo(1, duration: motion.fast, curve: AppCurves.press);
    } else {
      _controller.animateWith(
        SpringSimulation(
          AppSprings.press,
          _controller.value,
          0,
          _controller.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.scale(
      scale: 1 - (1 - widget.scale) * _controller.value,
      child: child,
    ),
    child: widget.child,
  );
}
