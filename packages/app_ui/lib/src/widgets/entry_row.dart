import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_type_palette.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/app_icon.dart';
import 'package:app_ui/src/widgets/fit_text.dart';
import 'package:app_ui/src/widgets/pressable.dart';
import 'package:app_ui/src/widgets/sprite_flight.dart';
import 'package:material_ui/material_ui.dart';

/// A row of the list: the sprite first, then the number over the name.
///
/// A row whose detail is saved is [mark]ed with the color of its type and
/// with two signs that do not depend on color: a spine at its edge and a
/// check at its end (AC-L15). The [selected] row of the two-pane layout is a
/// block of ink with an arrow.
///
/// Nothing in it animates opacity, clips or masks, so a long list stays
/// cheap to draw (G-U6).
class EntryRow extends StatefulWidget {
  /// Creates a row.
  const new({
    required this.number,
    required this.name,
    required this.sprite,
    required this.semanticLabel,
    required this.onPressed,
    this.mark,
    this.secondMark,
    this.selected = false,
    this.focusNode,
    this.onHighlightChanged,
    super.key,
  });

  /// The number as it is shown, like `#0025`.
  final String number;

  /// The name as it is shown.
  final String name;

  /// The image of the row, or its placeholder. It is drawn as a square that
  /// overhangs the line under the row.
  final Widget sprite;

  /// What a screen reader says of the row: its name, its number and
  /// whether it is saved.
  final String semanticLabel;

  /// Called when the row is pressed.
  final VoidCallback? onPressed;

  /// The colors of the first type, when the detail of the row is saved.
  final TypeColors? mark;

  /// The colors of the second type, for a saved detail that has two.
  final TypeColors? secondMark;

  /// Whether this is the row whose detail is open next to the list.
  final bool selected;

  /// The focus node of the row, to bring the focus back to it.
  final FocusNode? focusNode;

  /// Called with `true` while the pointer or the keyboard focus is on the
  /// row, to preview it on the cover.
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<EntryRow> {
  static const _pressedScale = 0.98;
  static const _hoveredSprite = 1.06;
  static const double _overhang = AppSpacing.s8;
  static const _savedIcon = 22.0;

  /// Whether the row became marked while it was on screen: only then does
  /// its spine draw itself.
  bool _markArrived = false;

  @override
  void didUpdateWidget(EntryRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mark == null && widget.mark != null) _markArrived = true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final metrics = AppMetrics.of(context);
    final motion = AppMotion.of(context);
    final EntryRow(:mark, :secondMark, :selected, :sprite) = widget;
    final foreground = selected ? colors.paper : colors.ink;
    return Pressable(
      onPressed: widget.onPressed,
      semanticLabel: widget.semanticLabel,
      selected: selected,
      focusNode: widget.focusNode,
      ringInside: true,
      ringColor: selected ? colors.paper : colors.ink,
      onHighlightChanged: widget.onHighlightChanged,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final hovered = states.contains(WidgetState.hovered);
        return AnimatedContainer(
          duration: pressed || hovered || selected ? motion.fast : motion.quick,
          constraints: BoxConstraints(minHeight: metrics.rowHeight),
          decoration: BoxDecoration(
            color: selected
                ? colors.ink
                : pressed
                ? colors.paperDeep
                : hovered
                ? colors.paperDim
                : colors.paper.withValues(alpha: 0),
            border: Border(bottom: BorderSide(color: colors.rule)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: AlignmentDirectional.centerStart,
            children: [
              PressScale(
                pressed: pressed,
                scale: _pressedScale,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: AppSpacing.s8 + metrics.sprite + AppSpacing.s6,
                    end: AppSpacing.s16,
                    top: AppSpacing.s4,
                    bottom: AppSpacing.s4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Text(
                          number: widget.number,
                          name: widget.name,
                          foreground: foreground,
                          mark: mark,
                          secondMark: secondMark ?? mark,
                          selected: selected,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s6),
                      SizedBox(
                        width: metrics.rowMark,
                        child: selected
                            ? AppIcon(AppIcons.forward, color: foreground)
                            : mark != null
                            ? AppIcon(
                                AppIcons.saved,
                                size: _savedIcon,
                                color: foreground,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                start: AppSpacing.s8,
                bottom: -_overhang,
                width: metrics.sprite,
                height: metrics.sprite,
                child: PressScale(
                  pressed: pressed,
                  scale: _pressedScale,
                  child: AnimatedScale(
                    scale: hovered && !motion.reduced ? _hoveredSprite : 1,
                    duration: hovered ? motion.fast : motion.quick,
                    child: SpriteFlight(number: widget.number, child: sprite),
                  ),
                ),
              ),
              if (mark != null)
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: -AppSizes.hairline,
                  width: AppSizes.rule,
                  child: _Spine(
                    mark.accent,
                    (secondMark ?? mark).accent,
                    draw: _markArrived,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Text extends StatelessWidget {
  const new({
    required this.number,
    required this.name,
    required this.foreground,
    required this.mark,
    required this.secondMark,
    required this.selected,
  });

  final String number;
  final String name;
  final Color foreground;
  final TypeColors? mark;
  final TypeColors? secondMark;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final mark = this.mark;
    final secondMark = this.secondMark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.translate(
          offset: const Offset(-AppSpacing.s6, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: mark == null
                  ? null
                  : LinearGradient(
                      colors: [mark.accent, (secondMark ?? mark).accent],
                    ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s6,
                vertical: AppSpacing.rowNumber,
              ),
              child: Text(
                number,
                style: text.rowNumber.copyWith(
                  color:
                      mark?.onAccent ??
                      (selected ? colors.paper : colors.inkSoft),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.rowNumber),
        FitText(
          name.toUpperCase(),
          style: text.rowName.copyWith(color: foreground),
        ),
      ],
    );
  }
}

/// The spine of a marked row: two halves, one per type.
///
/// With [draw] it draws itself from the top, which is what a row does when
/// it becomes marked in front of the user. A row that arrives marked has it
/// from the start, and so does every row under reduced motion.
class _Spine extends StatefulWidget {
  const new(this.top, this.bottom, {required this.draw});

  final Color top;
  final Color bottom;
  final bool draw;

  @override
  State<_Spine> createState() => _SpineState();
}

class _SpineState extends State<_Spine> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = AppMotion.of(context);
    if (widget.draw && !motion.reduced) {
      _controller.animateTo(
        1,
        duration: motion.emphasis,
        curve: AppCurves.enter,
      );
    } else {
      _controller.value = 1;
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
      scaleY: _controller.value,
      alignment: Alignment.topCenter,
      child: child,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [widget.top, widget.top, widget.bottom, widget.bottom],
          stops: const [0, 0.5, 0.5, 1],
        ),
      ),
    ),
  );
}
