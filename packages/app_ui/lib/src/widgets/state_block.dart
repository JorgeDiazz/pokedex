import 'dart:math' as math;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/entrance.dart';
import 'package:material_ui/material_ui.dart';

/// The motif of each state: each one is its own drawing, made of type.
enum StateMotifKind {
  /// Something failed: the number sign and four dashes where the digits
  /// should be.
  failure,

  /// There is nothing yet: the digits in outline, hollow.
  empty,

  /// It does not exist: the number, struck through.
  notFound,

  /// There is no connection: the number sign and four dots that light up
  /// one after the other.
  offline,
}

/// The motif of a state, drawn with the numerals of the display face
/// (AC-U3).
///
/// It is decoration: the title and the text of the state say what
/// happened, and screen readers skip this.
class StateMotif extends StatefulWidget {
  /// Creates the motif of [kind] at the given [size].
  const new({
    required this.kind,
    required this.text,
    required this.size,
    super.key,
  });

  /// Which motif to draw.
  final StateMotifKind kind;

  /// The characters of the motif. For [StateMotifKind.failure] and
  /// [StateMotifKind.offline], only the sign that goes before the dashes or
  /// the dots.
  final String text;

  /// The size of the numerals, in logical pixels.
  final double size;

  @override
  State<StateMotif> createState() => _StateMotifState();
}

class _StateMotifState extends State<StateMotif>
    with SingleTickerProviderStateMixin {
  /// When the line of a number that does not exist starts to strike it:
  /// once the numerals have popped in, which is a small entrance.
  static final Duration _strikeDelay = AppMotion.standard.base;

  /// How far over the baseline the middle of a numeral is, in em.
  static const _middle = 0.36;

  /// How much closer the numerals are drawn, in em, as the prototype
  /// tracks them.
  static const _tracking = -0.01;

  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = AppMotion.of(context);
    final length = switch (widget.kind) {
      StateMotifKind.notFound => _strikeDelay + motion.emphasis,
      StateMotifKind.offline => AppMotion.longest,
      StateMotifKind.failure || StateMotifKind.empty => Duration.zero,
    };
    if (motion.reduced || length == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller
        ..duration = length
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppTextStyles.of(context).numeral.copyWith(
      fontSize: widget.size,
      letterSpacing: _tracking * widget.size,
    );
    final kind = widget.kind;
    final glyphStyle = switch (kind) {
      StateMotifKind.empty => style.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.stroke
          ..color = colors.ink,
      ),
      StateMotifKind.notFound => style.copyWith(color: colors.inkSoft),
      StateMotifKind.failure ||
      StateMotifKind.offline => style.copyWith(color: colors.ink),
    };
    final glyphs = Text(
      widget.text,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: glyphStyle,
    );
    // Where the middle of the numerals is, whatever the font: a little
    // over a third of their size above the baseline.
    final sample = TextPainter(
      text: TextSpan(text: widget.text, style: glyphStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final middle =
        sample.computeDistanceToActualBaseline(TextBaseline.alphabetic) -
        widget.size * _middle;
    final lineHeight = sample.height;
    sample.dispose();
    return ExcludeSemantics(
      child: switch (kind) {
        StateMotifKind.empty => glyphs,
        StateMotifKind.notFound => CustomPaint(
          foregroundPainter: _StrikePainter(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(
                _strikeDelay.inMilliseconds /
                    (_strikeDelay + AppMotion.standard.emphasis).inMilliseconds,
                1,
                curve: AppCurves.enter,
              ),
            ),
            colors.ink,
            middle: middle,
            thickness: widget.size * 0.09,
          ),
          child: glyphs,
        ),
        StateMotifKind.failure || StateMotifKind.offline => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            glyphs,
            CustomPaint(
              size: Size(widget.size * 1.72, lineHeight),
              painter: _MarksPainter(
                _controller,
                colors.ink,
                middle: middle,
                thickness: widget.size * 0.12,
                dots: kind == StateMotifKind.offline,
              ),
            ),
          ],
        ),
      },
    );
  }
}

/// The line through a number that does not exist. It draws itself from the
/// left.
class _StrikePainter extends CustomPainter {
  new(
    this._progress,
    this._color, {
    required this.middle,
    required this.thickness,
  }) : super(repaint: _progress);

  final Animation<double> _progress;
  final Color _color;
  final double middle;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final overhang = size.width * 0.04;
    final length = (size.width + overhang * 2) * _progress.value;
    canvas.drawRect(
      Rect.fromLTWH(-overhang, middle - thickness / 2, length, thickness),
      Paint()..color = _color,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter oldDelegate) =>
      oldDelegate._color != _color ||
      oldDelegate.middle != middle ||
      oldDelegate.thickness != thickness;
}

/// The four marks after the number sign: dashes for a failure, dots for
/// no connection. The dots light up one after the other, once.
class _MarksPainter extends CustomPainter {
  new(
    this._progress,
    this._color, {
    required this.middle,
    required this.thickness,
    required this.dots,
  }) : super(repaint: _progress);

  final Animation<double> _progress;
  final Color _color;
  final double middle;
  final double thickness;
  final bool dots;

  static const _count = 4;
  static const _dim = 0.18;

  /// The part of the sequence that one dot takes to light up. The rest is
  /// the wait between a dot and the next.
  static const _share = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / _count;
    for (var index = 0; index < _count; index++) {
      final start = index * (1 - _share) / (_count - 1);
      final lit = ((_progress.value - start) / _share).clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(slot * (index + 0.5), middle),
          width: dots ? thickness : slot * 0.88,
          height: thickness,
        ),
        Paint()
          ..color = _color.withValues(
            alpha: dots
                ? _dim + (1 - _dim) * AppCurves.pulse.transform(lit)
                : 1,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_MarksPainter oldDelegate) =>
      oldDelegate._color != _color ||
      oldDelegate.middle != middle ||
      oldDelegate.thickness != thickness ||
      oldDelegate.dots != dots;
}

/// A whole state of a screen: its motif, what happened, what to do and the
/// one action that does it (AC-U3).
///
/// The parts come in one after the other. When [attempt] changes, which is
/// a retry that failed again, the block does not redraw: it shakes its
/// head. Screen readers hear the title and the text when the block appears
/// (AC-R9).
class StateBlock extends StatefulWidget {
  /// Creates the block of a state.
  const new({
    required this.motif,
    required this.motifText,
    required this.title,
    required this.body,
    required this.action,
    this.backdrop,
    this.attempt = 0,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.gutter,
      AppSpacing.s28,
      AppSpacing.gutter,
      AppSpacing.s40,
    ),
    super.key,
  });

  /// Which motif the block has.
  final StateMotifKind motif;

  /// The characters of the motif, as [StateMotif.text] takes them.
  final String motifText;

  /// What happened.
  final String title;

  /// Why, and what to do about it.
  final String body;

  /// The action of the state: retry, or go back to the list.
  final Widget action;

  /// What is drawn behind the block, at its top and bleeding off its end:
  /// the silhouette of the Pokémon that could not be loaded.
  final Widget? backdrop;

  /// How many times the action was tried. A change makes the block shake.
  final int attempt;

  /// The room around the content.
  final EdgeInsetsGeometry padding;

  @override
  State<StateBlock> createState() => _StateBlockState();
}

class _StateBlockState extends State<StateBlock>
    with SingleTickerProviderStateMixin {
  static const _nudge = 6.0;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: AppMotion.shake,
  );
  late final Animation<double> _offset = TweenSequence<double>([
    for (final (from, to) in const [
      (0.0, -_nudge),
      (-_nudge, _nudge),
      (_nudge, -_nudge),
      (-_nudge, _nudge),
      (_nudge, 0.0),
    ])
      TweenSequenceItem(
        tween: Tween(begin: from, end: to),
        weight: 1,
      ),
  ]).animate(_shake);

  @override
  void didUpdateWidget(StateBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attempt != oldWidget.attempt && !AppMotion.of(context).reduced) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final stagger = AppMotion.of(context).blockStagger;
    final compact = AppDensity.isCompact(context);
    final metrics = AppMetrics.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - widget.padding.horizontal;
        final fullTitle = text.stateTitle.fontSize ?? 0;
        final fullMotif = text.numeral.fontSize ?? 0;
        final titleSize = compact
            ? fullTitle
            : math.min(math.max(width * 0.09, 34), fullTitle).toDouble();
        final motifSize = compact
            ? fullMotif
            : math.min(math.max(width * 0.36, 104), 230).toDouble();
        final bodySize = text.body.fontSize ?? 0;
        return ClipRect(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: metrics.stateHeight),
            // In more height than it needs, as the rest of a screen, the
            // content sits in the middle and the backdrop stays at the top.
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                if (widget.backdrop case final backdrop?)
                  PositionedDirectional(
                    end: -constraints.maxWidth * 0.1,
                    top: AppSpacing.s8,
                    width: math.min(AppSizes.backdrop, width * 0.86),
                    child: ExcludeSemantics(
                      child: AspectRatio(aspectRatio: 1, child: backdrop),
                    ),
                  ),
                AnimatedBuilder(
                  animation: _offset,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(_offset.value, 0),
                    child: child,
                  ),
                  child: Padding(
                    padding: widget.padding,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Entrance(
                          style: EntranceStyle.pop,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: StateMotif(
                              kind: widget.motif,
                              text: widget.motifText,
                              size: motifSize,
                            ),
                          ),
                        ),
                        SizedBox(height: metrics.stateMotifGap),
                        Semantics(
                          container: true,
                          liveRegion: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Entrance(
                                delay: stagger,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: titleSize * 14,
                                  ),
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      widget.title.toUpperCase(),
                                      style: text.stateTitle.copyWith(
                                        fontSize: titleSize,
                                        color: colors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s10),
                              Entrance(
                                delay: stagger * 2,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.textScalerOf(context)
                                            .scale(bodySize) *
                                        0.6 *
                                        AppSizes.measure,
                                  ),
                                  child: Text(
                                    widget.body,
                                    style: text.body.copyWith(
                                      color: colors.inkSoft,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: metrics.stateActionGap),
                        Entrance(delay: stagger * 3, child: widget.action),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Draws its child, an image with transparency, as a flat shape in one
/// color: the silhouette behind a state.
class Silhouette extends StatelessWidget {
  /// Creates the silhouette of [child].
  const new({required this.child, super.key});

  /// The image to flatten.
  final Widget child;

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: ColorFilter.mode(
      AppColors.of(context).paperDeep,
      BlendMode.srcIn,
    ),
    child: child,
  );
}
