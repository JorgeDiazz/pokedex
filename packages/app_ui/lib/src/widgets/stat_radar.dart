import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_type_palette.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/info_tip.dart';
import 'package:app_ui/src/widgets/stat_bar.dart';
import 'package:material_ui/material_ui.dart';

/// One axis of a [StatRadar].
@immutable
class RadarAxis {
  /// Creates the axis of the stat called [label] with the given [value].
  const new({
    required this.label,
    required this.value,
    required this.semanticLabel,
  });

  /// The name of the stat, already translated.
  final String label;

  /// The value of the stat.
  final int value;

  /// What a screen reader says of the axis: the name, the value and
  /// whether it goes past the scale.
  final String semanticLabel;
}

/// The six base stats as a radar: a hexagon whose shape is the gradient of
/// the types, with every value also written next to its axis.
///
/// The outer ring is [ring], not the highest value a stat can have, because
/// against that one most shapes would be tiny. A value over [ring] breaks
/// out of the frame: its corner becomes an arrowhead and its figure is
/// inverted.
///
/// The scale takes no room. An info button opens a short explanation and,
/// while it is open, the chart writes the value of each ring on its own
/// lines (AC-D6). The shape grows from the center, one corner after the
/// other, while the figures count up; under reduced motion it is simply
/// there (AC-M2, AC-M5).
class StatRadar extends StatefulWidget {
  /// Creates the radar of the six [axes], clockwise from the top.
  const new({
    required this.axes,
    required this.primary,
    required this.infoLabel,
    required this.scaleTitle,
    required this.ringLabels,
    required this.overScaleNote,
    this.secondary,
    this.ring = outerRing,
    this.maximum = StatBar.fullScale,
    this.delay = Duration.zero,
    this.tipClearance,
    this.maxChartWidth,
    super.key,
  }) : assert(axes.length == 6, 'The radar has six axes'),
       assert(ringLabels.length == 3, 'The radar has three rings');

  /// The six stats, in the order they are drawn: clockwise from the top.
  final List<RadarAxis> axes;

  /// The colors of the first type.
  final TypeColors primary;

  /// The colors of the second type, when there is one.
  final TypeColors? secondary;

  /// What a screen reader says of the info button.
  final String infoLabel;

  /// The title of the explanation of the scale.
  final String scaleTitle;

  /// What each ring is called in the explanation, from the inner one to
  /// the outer one.
  final List<String> ringLabels;

  /// The note that shows next to the info button when a value goes past
  /// the outer ring.
  final String overScaleNote;

  /// The value of the outer ring by default: most shapes fill the chart,
  /// and few values go past it.
  static const outerRing = 150;

  /// The value of the outer ring. The two inner rings are at one and two
  /// thirds of it.
  final int ring;

  /// The highest value a stat can have.
  final int maximum;

  /// How long to wait before the shape starts to grow.
  final Duration delay;

  /// The room at the top of the screen that the explanation leaves free.
  /// Defaults to the one of [InfoTip].
  final double? tipClearance;

  /// The most that the chart may measure across. Next to a poster the
  /// screen gives it from the height of the pane, so the radar never asks
  /// for more height than there is. Defaults to 300, or to 176 with little
  /// height.
  ///
  /// The defaults give way to large text, so that the labels of an axis
  /// never touch the next ones; a width given here does not, so it has to
  /// leave room for them.
  final double? maxChartWidth;

  @override
  State<StatRadar> createState() => _StatRadarState();
}

class _StatRadarState extends State<StatRadar> with TickerProviderStateMixin {
  static const _maxPlot = 300.0;
  static const _maxCompactPlot = 176.0;
  static const _minPlot = 120.0;

  /// Width over height of the box of the hexagon.
  static const double _aspect = 180 / 208;

  /// The width of the name of a side axis, in em of its text.
  static const _sideEms = 5.4;

  /// How far the name of a side axis may reach into the margin of the page.
  static const double _overhang = AppSpacing.s8;

  /// Where the labels of the upper and the lower side axes sit, as a share
  /// of the height of the chart.
  static const _upperSide = 0.26;
  static const _lowerSide = 0.74;

  /// The most lines that the name of a side axis takes.
  static const _nameLines = 2;

  /// Where the info button sits, from the top start corner of the radar: a
  /// little into the margin of the page, as the design draws it.
  static const _infoStart = -13.0;

  late final AnimationController _grow = AnimationController(vsync: this);
  late final AnimationController _ticks = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = AppMotion.of(context);
    if (motion.reduced) {
      _grow.value = 1;
    } else {
      _grow
        ..duration =
            widget.delay + motion.statStagger * 5 + AppSprings.settleDuration
        ..forward();
    }
  }

  void _showScale(bool open) =>
      _ticks.animateTo(open ? 1 : 0, duration: AppMotion.of(context).quick);

  @override
  void dispose() {
    _grow.dispose();
    _ticks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final metrics = AppMetrics.of(context);
    final motion = AppMotion.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final gap = metrics.radarAxisGap;
    final figure = scaler.scale(text.radarValue.fontSize ?? 0) * 0.8;
    final nameWidth = scaler.scale(text.axisLabel.fontSize ?? 0) * _sideEms;
    // The name of a side axis may hang a little into the margin of the
    // page, as the design draws it; larger text takes its room from the
    // chart instead.
    final side = math.max(metrics.radarGutter, gap + nameWidth - _overhang);
    final top = gap + figure + AppSpacing.s6;
    final bottom = gap + figure + AppSpacing.s8;
    final over = widget.axes.any((axis) => axis.value > widget.ring);
    // The two labels on a side never touch: unless the screen gives its
    // width, the chart is at least as tall as needed to hold a figure over a
    // name between them. Larger text makes it larger, and the whole radar
    // shrinks to fit.
    final label =
        figure +
        metrics.radarFigureGap +
        scaler.scale(text.axisLabel.fontSize ?? 0) *
            (text.axisLabel.height ?? 1) *
            _nameLines;
    final leastPlot = (label + gap) / (_lowerSide - _upperSide) * _aspect;
    return LayoutBuilder(
      builder: (context, constraints) {
        final widest =
            widget.maxChartWidth ??
            (metrics == AppMetrics.compact ? _maxCompactPlot : _maxPlot);
        final fitted = math.min(
          math.max(constraints.maxWidth - side * 2, math.min(_minPlot, widest)),
          widest,
        );
        // A width that the screen gives holds: it comes from the height
        // there is.
        final plotWidth = widget.maxChartWidth == null
            ? math.max(fitted, leastPlot)
            : fitted;
        final plotHeight = plotWidth / _aspect;
        final plot = Rect.fromLTWH(side, top, plotWidth, plotHeight);
        final box = Size(plotWidth + side * 2, top + plotHeight + bottom);
        // What the box below shrinks by. The info button does not shrink
        // with it: it keeps its touch area and its sign at their size.
        final shrink = [
          1.0,
          constraints.maxWidth / box.width,
          constraints.maxHeight / box.height,
        ].reduce(math.min);
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox.fromSize(
            size: box,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fromRect(
                  rect: plot,
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _RadarPainter(
                        grow: _grow,
                        ticks: _ticks,
                        reaches: [
                          for (final axis in widget.axes) _reach(axis.value),
                        ],
                        overs: [
                          for (final axis in widget.axes)
                            axis.value > widget.ring,
                        ],
                        delay: widget.delay,
                        stagger: motion.statStagger,
                        ring: widget.ring,
                        colors: colors,
                        start: widget.primary.accent,
                        end: (widget.secondary ?? widget.primary).accent,
                        tickStyle: text.tick,
                      ),
                    ),
                  ),
                ),
                for (final (index, axis) in widget.axes.indexed)
                  _placed(
                    index,
                    plot,
                    box,
                    gap,
                    child: _AxisLabel(
                      axis: axis,
                      over: axis.value > widget.ring,
                      delay: widget.delay + motion.statStagger * index,
                      place: _AxisPlace.values[index],
                      nameWidth: nameWidth,
                    ),
                  ),
                PositionedDirectional(
                  start: _infoStart,
                  top: -AppSpacing.s8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The button keeps its size on screen, and its room in
                      // the row, while the note next to it shrinks with the
                      // radar.
                      SizedBox.square(
                        dimension: AppSizes.touchTarget / shrink,
                        child: Align(
                          alignment: AlignmentDirectional.topStart,
                          child: Transform.scale(
                            scale: 1 / shrink,
                            alignment: AlignmentDirectional.topStart,
                            child: InfoTip(
                              semanticLabel: widget.infoLabel,
                              title: widget.scaleTitle,
                              rows: [
                                for (final (index, label)
                                    in widget.ringLabels.indexed)
                                  (
                                    value: '${widget.ring * (index + 1) ~/ 3}',
                                    label: label,
                                  ),
                              ],
                              onOpenChanged: _showScale,
                              clearance:
                                  widget.tipClearance ??
                                  AppSizes.bar + AppSpacing.s16,
                            ),
                          ),
                        ),
                      ),
                      if (over)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: _noteRoom(context, box, shrink),
                          ),
                          child: _OverNote(widget.overScaleNote),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The width that the note over the scale has before the figure of the
  /// first axis, which sits in the middle: with less, the note wraps.
  double _noteRoom(BuildContext context, Size box, double shrink) {
    final figure = TextPainter(
      text: TextSpan(
        text: '${widget.axes.first.value}',
        style: AppTextStyles.of(context).radarValue,
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
    )..layout();
    final room =
        box.width / 2 -
        figure.width / 2 -
        (_infoStart + AppSizes.touchTarget / shrink) -
        AppSpacing.s8;
    figure.dispose();
    return math.max(room, AppSizes.touchTarget);
  }

  /// How far from the center the corner of [value] goes, where the outer
  /// ring is 100. Past the ring it grows up to a tenth more.
  double _reach(int value) {
    final ring = widget.ring;
    if (value <= ring) return value / ring * 100;
    return 100 + math.min(1, (value - ring) / (widget.maximum - ring)) * 10;
  }

  /// Puts the label of the axis [index] around the [plot], which sits in
  /// a [box].
  Widget _placed(
    int index,
    Rect plot,
    Size box,
    double gap, {
    required Widget child,
  }) => switch (_AxisPlace.values[index]) {
    _AxisPlace.top => Positioned(
      left: 0,
      right: 0,
      bottom: box.height - plot.top + gap,
      child: child,
    ),
    _AxisPlace.bottom => Positioned(
      left: 0,
      right: 0,
      top: plot.bottom + gap,
      child: child,
    ),
    _AxisPlace.upperRight || _AxisPlace.lowerRight => Positioned(
      left: plot.right + gap,
      top: plot.top + plot.height * (index == 1 ? _upperSide : _lowerSide),
      child: FractionalTranslation(
        translation: const Offset(0, -0.5),
        child: child,
      ),
    ),
    _AxisPlace.lowerLeft || _AxisPlace.upperLeft => Positioned(
      right: box.width - plot.left + gap,
      top: plot.top + plot.height * (index == 5 ? _upperSide : _lowerSide),
      child: FractionalTranslation(
        translation: const Offset(0, -0.5),
        child: child,
      ),
    ),
  };
}

/// Where the label of an axis goes around the hexagon, clockwise from the
/// top.
enum _AxisPlace { top, upperRight, lowerRight, bottom, lowerLeft, upperLeft }

class _AxisLabel extends StatelessWidget {
  const new({
    required this.axis,
    required this.over,
    required this.delay,
    required this.place,
    required this.nameWidth,
  });

  final RadarAxis axis;
  final bool over;
  final Duration delay;
  final _AxisPlace place;
  final double nameWidth;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final compact = AppDensity.isCompact(context);
    final metrics = AppMetrics.of(context);
    final figureStyle = text.radarValue.copyWith(
      color: over ? colors.paper : colors.ink,
    );
    final count = CountUp(value: axis.value, delay: delay, style: figureStyle);
    final figure = over
        ? ColoredBox(
            color: colors.ink,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: (figureStyle.fontSize ?? 0) * 0.12,
                vertical: (figureStyle.fontSize ?? 0) * 0.04,
              ),
              child: count,
            ),
          )
        : count;
    final name = Text(
      axis.label,
      style: text.axisLabel.copyWith(color: colors.inkSoft),
      textAlign: switch (place) {
        _AxisPlace.lowerLeft || _AxisPlace.upperLeft => TextAlign.end,
        _ => TextAlign.start,
      },
    );
    final gap = SizedBox(width: metrics.radarNameGap);
    final label = switch (place) {
      // The figure stays on the axis: the name hangs at its side.
      _AxisPlace.top => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Spacer(),
          figure,
          Expanded(
            child: Row(
              children: [
                gap,
                Flexible(child: name),
              ],
            ),
          ),
        ],
      ),
      // With little height the corner at the right belongs to the total.
      _AxisPlace.bottom when compact => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(child: name),
                gap,
              ],
            ),
          ),
          figure,
          const Spacer(),
        ],
      ),
      _AxisPlace.bottom => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Spacer(),
          figure,
          Expanded(
            child: Row(
              children: [
                gap,
                Flexible(child: name),
              ],
            ),
          ),
        ],
      ),
      _AxisPlace.upperRight || _AxisPlace.lowerRight => SizedBox(
        width: nameWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: figure),
            SizedBox(height: metrics.radarFigureGap),
            name,
          ],
        ),
      ),
      _AxisPlace.lowerLeft || _AxisPlace.upperLeft => SizedBox(
        width: nameWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: figure),
            SizedBox(height: metrics.radarFigureGap),
            name,
          ],
        ),
      ),
    };
    return Semantics(
      container: true,
      label: axis.semanticLabel,
      excludeSemantics: true,
      child: label,
    );
  }
}

/// The note next to the info button: an arrowhead, like the corner that
/// broke out of the frame, and a few words.
class _OverNote extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppTextStyles.of(context).captionMono
        .copyWith(color: colors.ink);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size.square(AppSpacing.s10),
            painter: _ArrowheadPainter(colors.ink),
          ),
        ),
        const SizedBox(width: AppSpacing.s6),
        Flexible(child: Text(text.toUpperCase(), style: style)),
      ],
    );
  }
}

class _ArrowheadPainter extends CustomPainter {
  const new(this._color);

  final Color _color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close(),
    Paint()..color = _color,
  );

  @override
  bool shouldRepaint(_ArrowheadPainter oldDelegate) =>
      oldDelegate._color != _color;
}

/// Paints the hexagon. The outer ring is 100 units from the center, in a
/// box of 180 by 208.
class _RadarPainter extends CustomPainter {
  new({
    required this.grow,
    required this.ticks,
    required this.reaches,
    required this.overs,
    required this.delay,
    required this.stagger,
    required this.ring,
    required this.colors,
    required this.start,
    required this.end,
    required this.tickStyle,
  }) : super(repaint: Listenable.merge([grow, ticks]));

  final AnimationController grow;
  final Animation<double> ticks;
  final List<double> reaches;
  final List<bool> overs;
  final Duration delay;
  final Duration stagger;
  final int ring;
  final AppColors colors;
  final Color start;
  final Color end;
  final TextStyle tickStyle;

  static const _units = 180.0;
  static const _dot = 6.8;

  /// The corner [index] at [radius] units from the center, clockwise from
  /// the top.
  static Offset _spot(int index, double radius) => Offset(
    radius * math.sin(index * math.pi / 3),
    -radius * math.cos(index * math.pi / 3),
  );

  static Path _hexagon(double radius) =>
      Path()..addPolygon([for (var k = 0; k < 6; k++) _spot(k, radius)], true);

  /// How much of its way the corner [index] has grown.
  double _grown(int index) {
    final total = grow.duration;
    if (total == null || grow.value >= 1) return grow.value >= 1 ? 1 : 0;
    final elapsed = total * grow.value - delay - stagger * index;
    final t = elapsed.inMicroseconds / AppSprings.settleDuration.inMicroseconds;
    return AppSprings.settleCurve.transform(t.clamp(0, 1));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / _units;
    final shown = ticks.value;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(unit);
    Paint line(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width / unit
      ..strokeJoin = StrokeJoin.miter
      ..color = color;

    canvas.drawPath(_hexagon(100), Paint()..color = colors.paperDim);
    final grid = line(
      Color.lerp(colors.rule, colors.inkSoft, shown) ?? colors.rule,
      AppSizes.hairline,
    );
    canvas
      ..drawPath(_hexagon(100 / 3), grid)
      ..drawPath(_hexagon(200 / 3), grid);
    final spoke = line(colors.rule, AppSizes.hairline);
    for (var k = 0; k < 6; k++) {
      canvas.drawLine(Offset.zero, _spot(k, 100), spoke);
    }
    canvas.drawPath(_hexagon(100), line(colors.ink, AppSizes.outline));

    final corners = [
      for (var k = 0; k < 6; k++) _spot(k, reaches[k] * _grown(k)),
    ];
    final shape = Path()..addPolygon(corners, true);
    final bounds = shape.getBounds();
    if (!bounds.isEmpty) {
      canvas.drawPath(
        shape,
        Paint()
          ..shader = ui.Gradient.linear(
            bounds.topLeft,
            bounds.bottomRight,
            [start, end],
            const [0.3, 0.7],
          ),
      );
    }
    canvas.drawPath(shape, line(colors.ink, 3));

    final dotFill = Paint()..color = colors.ink;
    final dotEdge = line(colors.paper, AppSizes.outline);
    for (var k = 0; k < 6; k++) {
      final mark = overs[k]
          ? (Path()..addPolygon(const [
              Offset(0, -2),
              Offset(6, 12),
              Offset(-6, 12),
            ], true))
          : (Path()..addRect(
              Rect.fromCenter(center: Offset.zero, width: _dot, height: _dot),
            ));
      canvas
        ..save()
        ..translate(corners[k].dx, corners[k].dy)
        ..rotate(overs[k] ? k * math.pi / 3 : 0)
        ..drawPath(mark, dotFill)
        ..drawPath(mark, dotEdge)
        ..restore();
    }
    if (shown > 0) _paintTicks(canvas, unit, shown);
  }

  /// Writes the value of each ring on the ring itself, between two axes,
  /// on a small tag that reads over the shape.
  void _paintTicks(Canvas canvas, double unit, double opacity) {
    final apothem = math.cos(math.pi / 6);
    for (var n = 1; n <= 3; n++) {
      final label = TextPainter(
        text: TextSpan(
          text: '${ring * n ~/ 3}',
          style: tickStyle.copyWith(
            color: colors.inkSoft.withValues(alpha: opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final distance = (n * 100 / 3 * apothem - 5) * unit;
      final center = Offset(distance * 0.5, -distance * apothem);
      final tag = Rect.fromCenter(
        center: center,
        width: label.width + AppSpacing.s8,
        height: label.height + AppSpacing.s4,
      );
      canvas
        ..save()
        ..scale(1 / unit)
        ..drawRect(
          tag,
          Paint()..color = colors.paperDim.withValues(alpha: opacity),
        )
        ..drawRect(
          tag,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.stroke
            ..color = colors.ink.withValues(alpha: opacity),
        );
      label.paint(canvas, tag.center - label.size.center(Offset.zero));
      canvas.restore();
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_RadarPainter oldDelegate) => true;
}
