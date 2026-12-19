import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_type_palette.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/fit_text.dart';
import 'package:app_ui/src/widgets/pressable.dart';
import 'package:app_ui/src/widgets/sprite_flight.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// The poster of a detail: a field of color that bleeds to the edges, the
/// number behind it, giant and almost transparent, the name in the display
/// face and the artwork, which hangs out of the field.
///
/// The number shows from the first instant. Until the types are known the
/// field is neutral. When [primary] arrives, its color floods the field as a
/// circle that grows from [floodOrigin]; with two types the field is their
/// gradient (AC-D7, AC-M2). Under reduced motion the color fades in.
///
/// It fills the box it gets. A box wider than tall, or [landscape], moves
/// the name to the bottom and the artwork to the right.
class Poster extends StatefulWidget {
  /// Creates the poster.
  const new({
    required this.number,
    required this.ghost,
    this.name,
    this.primary,
    this.secondary,
    this.sprite,
    this.artwork,
    this.artworkSemanticLabel,
    this.floodOrigin,
    this.landscape = false,
    this.ghostShift = Offset.zero,
    this.nameFocusNode,
    super.key,
  });

  /// How tall the poster is in a pane of [paneHeight] where it sits over
  /// the data: a little more than half, and never under 400.
  static double heightFor(double paneHeight) =>
      math.max(paneHeight * 0.56, 400);

  /// How far the artwork hangs under the poster when it sits over the data.
  static const double overhang = AppSpacing.s48;

  /// Where the artwork sits in a poster of [size], measured from its start
  /// edge.
  ///
  /// In a [landscape] poster it hangs past the end side, over what is next
  /// to the poster; otherwise it hangs [overhang] under the bottom. Nothing
  /// that is not the poster should be drawn under it.
  static Rect artRect(Size size, {required bool landscape}) {
    if (landscape) {
      final side = math.min(size.width, size.height * 0.6);
      return Rect.fromLTWH(
        size.width * 1.133 - side,
        size.height * 0.46 - side / 2,
        side,
        side,
      );
    }
    final side = math.min(300, size.width * 0.78).toDouble();
    return Rect.fromLTWH(
      (size.width - side) / 2,
      size.height + overhang - side,
      side,
      side,
    );
  }

  /// The number over the name, like `#0006`.
  final String number;

  /// The digits drawn giant behind everything, like `0006`.
  final String ghost;

  /// The name, when it is already known.
  final String? name;

  /// The colors of the first type, once the detail is loaded.
  final TypeColors? primary;

  /// The colors of the second type, when there is one.
  final TypeColors? secondary;

  /// The small image, which holds the place of the artwork.
  final Widget? sprite;

  /// The official artwork. When it arrives it dissolves over [sprite].
  final Widget? artwork;

  /// What a screen reader says of the artwork.
  final String? artworkSemanticLabel;

  /// Where the color starts to flood from, in the coordinates of the
  /// poster: the point that was touched. Defaults to the center.
  final Offset? floodOrigin;

  /// Whether the poster takes the side of a pane instead of its top.
  final bool landscape;

  /// How far the giant number is moved from its place, for the parallax of
  /// a scroll or of the pointer.
  final Offset ghostShift;

  /// The focus node of the name, to move the keyboard focus into the
  /// detail (AC-R5).
  final FocusNode? nameFocusNode;

  @override
  State<Poster> createState() => _PosterState();
}

class _PosterState extends State<Poster> with TickerProviderStateMixin {
  static const _ghostOpacity = 0.14;
  static const _settleFrom = 0.94;

  late final AnimationController _flood = AnimationController(vsync: this);
  late final AnimationController _dissolve = AnimationController(vsync: this);
  late final AnimationController _settle = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.primary != null) _startFlood();
    if (widget.artwork != null) _startDissolve();
  }

  @override
  void didUpdateWidget(Poster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.primary == null && widget.primary != null) _startFlood();
    if (widget.primary == null) _flood.value = 0;
    if (oldWidget.artwork == null && widget.artwork != null) _startDissolve();
    if (widget.artwork == null) _dissolve.value = 0;
  }

  void _startFlood() {
    final motion = AppMotion.of(context);
    _flood.animateTo(
      1,
      duration: motion.emphasis,
      curve: motion.reduced ? AppCurves.fade : AppCurves.enter,
    );
  }

  void _startDissolve() {
    final motion = AppMotion.of(context);
    _dissolve.animateTo(1, duration: motion.base);
    if (motion.reduced) return;
    _settle.animateWith(SpringSimulation(AppSprings.settle, _settleFrom, 1, 0));
  }

  @override
  void dispose() {
    _flood.dispose();
    _dissolve.dispose();
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final compact = AppDensity.isCompact(context);
    final primary = widget.primary;
    final onField = primary?.onField ?? colors.ink;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final landscape = widget.landscape;
        final ghostSize = landscape
            ? size.width * 0.69
            : math.min(size.width * 0.52, text.numeral.fontSize ?? 240);
        final ghostStyle = text.numeral.copyWith(
          fontSize: ghostSize,
          color: onField.withValues(alpha: _ghostOpacity),
        );
        final art = Poster.artRect(size, landscape: landscape);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(
                  painter: _FieldPainter(
                    _flood,
                    base: colors.paperDim,
                    start: primary?.field,
                    end: (widget.secondary ?? primary)?.field,
                    origin: widget.floodOrigin,
                    fade: AppMotion.of(context).reduced,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PositionedDirectional(
                        end: -ghostSize * (landscape ? 0.04 : 0.05),
                        top: landscape ? -ghostSize * 0.02 : size.height * 0.3,
                        child: Transform.translate(
                          offset: widget.ghostShift,
                          child: ExcludeSemantics(
                            child: Text(
                              widget.ghost,
                              style: ghostStyle,
                              softWrap: false,
                              textScaler: TextScaler.noScaling,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: art.left,
              top: art.top,
              width: art.width,
              height: art.height,
              child: _art(colors),
            ),
            PositionedDirectional(
              start: landscape
                  ? (compact ? AppSpacing.s16 : size.width * 0.089)
                  : AppSpacing.gutter,
              end: landscape ? size.width * 0.067 : AppSpacing.gutter,
              top: landscape ? null : AppSizes.bar + AppSpacing.s6,
              bottom: landscape
                  ? (compact ? AppSpacing.s12 : size.height * 0.045)
                  : null,
              child: _Title(
                number: widget.number,
                name: widget.name,
                color: onField,
                nameSize: landscape && !compact
                    ? (size.width * 0.244).clamp(40, 108)
                    : null,
                focusNode: widget.nameFocusNode,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _art(AppColors colors) => SpriteFlight(
    number: widget.number,
    child: PosterArt(
      sprite: widget.sprite,
      artwork: widget.artwork,
      semanticLabel: widget.artworkSemanticLabel,
      dissolve: _dissolve,
      settle: _settle,
      shadow: colors.ink,
    ),
  );
}

class _Title extends StatelessWidget {
  const new({
    required this.number,
    required this.name,
    required this.color,
    required this.nameSize,
    required this.focusNode,
  });

  final String number;
  final String? name;
  final Color color;
  final double? nameSize;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final text = AppTextStyles.of(context);
    final nameStyle = text.heroName.copyWith(color: color, fontSize: nameSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(number, style: text.heroNumber.copyWith(color: color)),
        const SizedBox(height: AppSpacing.s4),
        // The focus lands here when the keyboard opens a detail (AC-R5),
        // and shows as it does on a control.
        Focus(
          focusNode: focusNode,
          child: Builder(
            builder: (context) => CustomPaint(
              foregroundPainter:
                  Focus.of(context).hasPrimaryFocus &&
                      FocusManager.instance.highlightMode ==
                          FocusHighlightMode.traditional
                  ? FocusRingPainter(color)
                  : null,
              child: Semantics(
                header: true,
                child: FitText((name ?? ' ').toUpperCase(), style: nameStyle),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The place of the artwork of a [Poster]: a contact shadow, the sprite
/// and, over it, the artwork once it arrives.
///
/// The poster lays it out where [Poster.artRect] says. Its box is the
/// square that the artwork is drawn in, which is what a check of what the
/// artwork covers measures.
class PosterArt extends StatelessWidget {
  /// Creates the place of the artwork.
  const new({
    required this.sprite,
    required this.artwork,
    required this.semanticLabel,
    required this.dissolve,
    required this.settle,
    required this.shadow,
    super.key,
  });

  /// The sprite, drawn until the artwork arrives.
  final Widget? sprite;

  /// The official artwork, once it arrives.
  final Widget? artwork;

  /// What screen readers say of the artwork.
  final String? semanticLabel;

  /// How far the artwork has dissolved over the sprite, from 0 to 1.
  final Animation<double> dissolve;

  /// The scale that the artwork settles to as it arrives.
  final Animation<double> settle;

  /// The color of the contact shadow.
  final Color shadow;

  static const _shadowOpacity = 0.16;

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: settle,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: const Alignment(0, 0.82),
          child: FractionallySizedBox(
            widthFactor: 0.64,
            heightFactor: 0.07,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: const OvalBorder(),
                color: shadow.withValues(alpha: _shadowOpacity),
              ),
            ),
          ),
        ),
        if (sprite case final sprite?)
          FadeTransition(
            opacity: ReverseAnimation(dissolve),
            child: ExcludeSemantics(child: sprite),
          ),
        if (artwork case final artwork?)
          FadeTransition(
            opacity: dissolve,
            child: Semantics(
              image: true,
              label: semanticLabel,
              child: ExcludeSemantics(child: artwork),
            ),
          ),
      ],
    ),
  );
}

/// Paints the field: neutral first, then the gradient of the types, which
/// comes in as a growing circle or, with [fade], as a fade.
class _FieldPainter extends CustomPainter {
  new(
    this._progress, {
    required this.base,
    required this.start,
    required this.end,
    required this.origin,
    required this.fade,
  }) : super(repaint: _progress);

  final Animation<double> _progress;
  final Color base;
  final Color? start;
  final Color? end;
  final Offset? origin;
  final bool fade;

  /// The angle of the gradient, as CSS measures it: 0 points up and the
  /// angle grows clockwise.
  static const double _angle = 125 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final field = Offset.zero & size;
    canvas.drawRect(field, Paint()..color = base);
    final (start, end) = (this.start, this.end);
    final progress = _progress.value;
    if (start == null || end == null || progress == 0) return;
    final direction = Offset(math.sin(_angle), -math.cos(_angle));
    final reach =
        (size.width * direction.dx.abs() + size.height * direction.dy.abs()) /
        2;
    final alpha = fade ? progress : 1.0;
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        field.center - direction * reach,
        field.center + direction * reach,
        [
          start.withValues(alpha: alpha),
          start.withValues(alpha: alpha),
          end.withValues(alpha: alpha),
          end.withValues(alpha: alpha),
        ],
        const [0, 0.22, 0.78, 1],
      );
    if (fade || progress >= 1) {
      canvas.drawRect(field, paint);
      return;
    }
    final from = origin ?? field.center;
    final farthest = Offset(
      math.max(from.dx, size.width - from.dx),
      math.max(from.dy, size.height - from.dy),
    ).distance;
    canvas.drawCircle(from, farthest * progress, paint);
  }

  @override
  bool shouldRepaint(_FieldPainter oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.origin != origin ||
      oldDelegate.fade != fade;
}

/// The bar over a detail: the way back and, once the poster has scrolled
/// away, the number and the name over the gradient of the types.
class PosterBar extends StatelessWidget {
  /// Creates the bar.
  const new({
    required this.leading,
    required this.title,
    required this.collapsed,
    this.primary,
    this.secondary,
    super.key,
  });

  /// The control at the start of the bar: the way back.
  final Widget leading;

  /// The number and the name. It repeats the poster, so screen readers skip
  /// it.
  final String title;

  /// Whether the poster has scrolled under the bar.
  final bool collapsed;

  /// The colors of the first type, once the detail is loaded.
  final TypeColors? primary;

  /// The colors of the second type, when there is one.
  final TypeColors? secondary;

  /// The color of what sits on a poster of [primary], or on the bar over
  /// it: the way back uses it.
  static Color foregroundOf(BuildContext context, TypeColors? primary) =>
      primary?.onField ?? AppColors.of(context).ink;

  static const _titleRise = 8.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(context);
    final primary = this.primary;
    final shown = collapsed ? 1.0 : 0.0;
    return SizedBox(
      height: AppSizes.bar,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            opacity: shown,
            duration: motion.quick,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: primary == null ? colors.paperDim : null,
                gradient: primary == null
                    ? null
                    : LinearGradient(
                        colors: [primary.field, (secondary ?? primary).field],
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  child: ExcludeSemantics(
                    child: AnimatedOpacity(
                      opacity: shown,
                      duration: motion.quick,
                      child: AnimatedSlide(
                        offset: collapsed || motion.reduced
                            ? Offset.zero
                            : const Offset(0, _titleRise / AppSizes.icon),
                        duration: motion.base,
                        curve: AppCurves.enter,
                        child: FitText(
                          title.toUpperCase(),
                          style: AppTextStyles.of(context).barTitle
                              .copyWith(color: foregroundOf(context, primary)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
