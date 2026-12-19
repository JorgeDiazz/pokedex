import 'dart:math' as math;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/entrance.dart';
import 'package:app_ui/src/widgets/pressable.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A line of an [InfoTip]: a value and what it means.
typedef InfoTipRow = ({String value, String label});

/// An info button that opens a short explanation next to itself.
///
/// The button is a circle of 48 that is always seen: a neutral surface with
/// a hairline around it and its sign in the middle. It fills with ink while
/// the pointer is over it or the explanation is open (AC-R8).
///
/// The explanation opens over the button, so it never covers what it
/// explains, and under it only when there is no room above. It closes on a
/// second press, on a press anywhere else and with Escape wherever the focus
/// is, which also brings the focus back to the button (AC-D6).
class InfoTip extends StatefulWidget {
  /// Creates the button and its explanation.
  const new({
    required this.semanticLabel,
    required this.title,
    required this.rows,
    this.glyph = 'i',
    this.onOpenChanged,
    this.clearance = AppSizes.bar + AppSpacing.s16,
    super.key,
  });

  /// What a screen reader says of the button.
  final String semanticLabel;

  /// The title of the explanation.
  final String title;

  /// The lines of the explanation.
  final List<InfoTipRow> rows;

  /// The sign inside the round mark of the button.
  final String glyph;

  /// Called with `true` when the explanation opens and with `false` when it
  /// closes.
  final ValueChanged<bool>? onOpenChanged;

  /// The room at the top of the screen that the explanation must leave
  /// free, like the bar of the detail. Without that room over the button,
  /// the explanation opens under it.
  final double clearance;

  @override
  State<InfoTip> createState() => _InfoTipState();
}

class _InfoTipState extends State<InfoTip> {
  final _portal = OverlayPortalController();
  final _focusNode = FocusNode(debugLabel: 'InfoTip');

  bool get _open => _portal.isShowing;

  void _setOpen({required bool open, bool refocus = false}) {
    if (open == _open) return;
    setState(open ? _portal.show : _portal.hide);
    if (open) {
      FocusManager.instance.addEarlyKeyEventHandler(_onKey);
    } else {
      FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    }
    if (open || refocus) _focusNode.requestFocus();
    widget.onOpenChanged?.call(open);
  }

  /// Escape, wherever the focus is and before any shortcut under it, as
  /// the prototype listens for it on the whole page.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    _setOpen(open: false, refocus: true);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final motion = AppMotion.of(context);
    return TapRegion(
      groupId: this,
      onTapOutside: (_) => _setOpen(open: false),
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: (context, info) => CustomMultiChildLayout(
          delegate: _TipLayout(
            anchor: MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            ),
            clearance: widget.clearance + MediaQuery.paddingOf(context).top,
          ),
          children: [
            LayoutId(
              id: _TipPart.caret,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: SizedBox.square(
                  dimension: _TipLayout.caret * math.sqrt2,
                  child: ColoredBox(color: colors.ink),
                ),
              ),
            ),
            LayoutId(
              id: _TipPart.tip,
              child: TapRegion(
                groupId: this,
                child: Entrance(
                  duration: motion.quick,
                  distance: AppSpacing.s4,
                  child: _Tip(title: widget.title, rows: widget.rows),
                ),
              ),
            ),
          ],
        ),
        child: Pressable(
          onPressed: () => _setOpen(open: !_open),
          semanticLabel: widget.semanticLabel,
          expanded: _open,
          focusNode: _focusNode,
          ringInside: true,
          circular: true,
          builder: (context, states) {
            final filled = _open || states.contains(WidgetState.hovered);
            return AnimatedContainer(
              duration: motion.fast,
              width: AppSizes.touchTarget,
              height: AppSizes.touchTarget,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: filled
                    ? colors.ink
                    : colors.ink.withValues(
                        alpha: states.contains(WidgetState.pressed)
                            ? AppOpacity.surfaceActive
                            : AppOpacity.surface,
                      ),
                shape: CircleBorder(
                  side: BorderSide(
                    color: filled
                        ? colors.ink
                        : colors.ink.withValues(alpha: AppOpacity.rule),
                  ),
                ),
              ),
              child: Text(
                widget.glyph,
                textScaler: TextScaler.noScaling,
                style: text.segment.copyWith(
                  letterSpacing: 0,
                  color: filled ? colors.paper : colors.ink,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

enum _TipPart { caret, tip }

/// Puts the explanation over its button, or under it when the room above
/// is less than its height plus the clearance, and keeps it on screen.
class _TipLayout extends MultiChildLayoutDelegate {
  new({required this.anchor, required this.clearance});

  /// The box of the button, in the coordinates of the overlay.
  final Rect anchor;
  final double clearance;

  /// The height of the caret that points at the button.
  static const double caret = 6;
  static const _maxWidth = 216.0;
  static const _widthShare = 0.66;
  static const _overlap = 2.0;
  static const _margin = 8.0;

  /// How far from the start of the button the explanation starts, so that
  /// it lines up with the content under the button.
  static const _inset = 13.0;

  @override
  void performLayout(Size size) {
    final tip = layoutChild(
      _TipPart.tip,
      BoxConstraints(maxWidth: math.min(_maxWidth, size.width * _widthShare)),
    );
    layoutChild(_TipPart.caret, const BoxConstraints());
    final above = anchor.top - tip.height - _margin >= clearance;
    final top = above
        ? anchor.top + _overlap - tip.height
        : anchor.bottom - _overlap;
    final left = math.max(
      _margin,
      math.min(anchor.left + _inset, size.width - tip.width - _margin),
    );
    positionChild(_TipPart.tip, Offset(left, top));
    const half = caret * math.sqrt2 / 2;
    positionChild(
      _TipPart.caret,
      Offset(anchor.center.dx - half, (above ? top + tip.height : top) - half),
    );
  }

  @override
  bool shouldRelayout(_TipLayout oldDelegate) =>
      oldDelegate.anchor != anchor || oldDelegate.clearance != clearance;
}

class _Tip extends StatelessWidget {
  const new({required this.title, required this.rows});

  final String title;
  final List<InfoTipRow> rows;

  /// The width of the column of values, in em of its text.
  static const _valueEms = 2.1;
  static const _labelOpacity = 0.84;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final valueWidth =
        MediaQuery.textScalerOf(context).scale(text.tipValue.fontSize ?? 0) *
        _valueEms;
    return Semantics(
      container: true,
      liveRegion: true,
      child: ColoredBox(
        color: colors.ink,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tipSide,
            AppSpacing.tipTop,
            AppSpacing.tipSide,
            AppSpacing.s12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: text.tipTitle.copyWith(color: colors.paper),
              ),
              const SizedBox(height: AppSpacing.s8),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      SizedBox(
                        width: valueWidth,
                        child: Text(
                          row.value,
                          textAlign: TextAlign.end,
                          style: text.tipValue.copyWith(color: colors.paper),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s10),
                      Flexible(
                        child: Text(
                          row.label,
                          style: text.tip.copyWith(
                            color: colors.paper.withValues(
                              alpha: _labelOpacity,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
