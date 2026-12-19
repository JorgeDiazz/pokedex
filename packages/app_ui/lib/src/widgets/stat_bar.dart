import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A whole number that counts up to its [value] when it first appears.
///
/// Under reduced motion it shows the value at once (AC-M5). Screen readers
/// are told nothing here: the component that uses it says the final value.
class CountUp extends StatefulWidget {
  /// Creates a number that counts up to [value] after [delay].
  const new({
    required this.value,
    required this.style,
    this.delay = Duration.zero,
    this.textAlign,
    super.key,
  });

  /// Where the count ends.
  final int value;

  /// The style of the number.
  final TextStyle style;

  /// How long to wait before the count starts.
  final Duration delay;

  /// How the number is aligned in its box.
  final TextAlign? textAlign;

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  Animation<double> _progress = const AlwaysStoppedAnimation(1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _progress = delayed(
      _controller,
      AppMotion.of(context),
      delay: widget.delay,
      length: AppMotion.of(context).slow,
      curve: AppCurves.count,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, _) => Text(
      '${(widget.value * _progress.value).round()}',
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: 1,
      softWrap: false,
    ),
  );
}

/// Runs [controller] once so that the animation it returns waits [delay]
/// and then takes [length] with [curve].
///
/// Under reduced motion there is no wait and no run: the animation is
/// already at its end. The wait is part of the run of the controller, never
/// a timer, so a test can settle it.
Animation<double> delayed(
  AnimationController controller,
  AppMotion motion, {
  required Duration delay,
  required Duration length,
  required Curve curve,
}) {
  if (motion.reduced || length == Duration.zero) {
    controller.value = 1;
    return const AlwaysStoppedAnimation(1);
  }
  final total = delay + length;
  controller
    ..duration = total
    ..forward();
  return CurvedAnimation(
    parent: controller,
    curve: Interval(
      delay.inMicroseconds / total.inMicroseconds,
      1,
      curve: curve,
    ),
  );
}

/// One base stat: its name, its value and a bar that fills to it.
///
/// The bar fills on a spring while the number counts up; under reduced
/// motion both are simply there (AC-M2, AC-M5). The end of the fill is
/// capped in ink, so the value stays readable on any type color. With large
/// text the bar moves under the name instead of squeezing it (AC-R8).
class StatBar extends StatefulWidget {
  /// Creates the bar of a stat.
  const new({
    required this.label,
    required this.value,
    required this.color,
    required this.semanticLabel,
    this.maximum = fullScale,
    this.delay = Duration.zero,
    super.key,
  });

  /// The name of the stat, already translated.
  final String label;

  /// The value of the stat.
  final int value;

  /// The highest value a base stat can have, which fills a bar by default.
  static const fullScale = 255;

  /// The value that fills the whole bar.
  final int maximum;

  /// The color of the fill: the accent of the first type.
  final Color color;

  /// What a screen reader says: the name, the value and the maximum.
  final String semanticLabel;

  /// How long to wait before the bar starts to fill, to stagger several.
  final Duration delay;

  @override
  State<StatBar> createState() => _StatBarState();
}

class _StatBarState extends State<StatBar> with SingleTickerProviderStateMixin {
  /// The width of the name, in em of its text: room for the longest one.
  static const _labelEms = 9.4;

  /// The width of the value, in em of its text: three monospaced figures.
  static const _valueEms = 1.8;
  static const _minTrack = 96.0;
  static const _cap = 3.0;

  late final AnimationController _controller = AnimationController(vsync: this);
  Animation<double> _fill = const AlwaysStoppedAnimation(1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _fill = delayed(
      _controller,
      AppMotion.of(context),
      delay: widget.delay,
      length: AppSprings.settleDuration,
      curve: AppSprings.settleCurve,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final metrics = AppMetrics.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final labelWidth = scaler.scale(text.statLabel.fontSize ?? 0) * _labelEms;
    final valueWidth = scaler.scale(text.statValue.fontSize ?? 0) * _valueEms;
    final label = Text(
      widget.label,
      style: text.statLabel.copyWith(color: colors.ink),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    // A font with wider figures than the one of the design shrinks them
    // into their column instead of cutting them.
    final value = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: CountUp(
        value: widget.value,
        delay: widget.delay,
        style: text.statValue.copyWith(color: colors.ink),
      ),
    );
    final track = SizedBox(
      height: metrics.statTrack,
      child: CustomPaint(
        painter: _BarPainter(
          _fill,
          fraction: (widget.value / widget.maximum).clamp(0, 1),
          track: colors.paperDeep,
          fill: widget.color,
          cap: colors.ink,
          capWidth: _cap,
          fromRight: Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    );
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: metrics.statHeight),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gap = metrics.statGap;
            final wide =
                constraints.maxWidth >=
                labelWidth + valueWidth + _minTrack + gap * 2;
            if (wide) {
              return Row(
                children: [
                  SizedBox(width: labelWidth, child: label),
                  SizedBox(width: gap),
                  SizedBox(width: valueWidth, child: value),
                  SizedBox(width: gap),
                  Expanded(child: track),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(child: label),
                      SizedBox(width: gap),
                      value,
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  track,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  new(
    this._progress, {
    required this.fraction,
    required this.track,
    required this.fill,
    required this.cap,
    required this.capWidth,
    required this.fromRight,
  }) : super(repaint: _progress);

  final Animation<double> _progress;
  final double fraction;
  final Color track;
  final Color fill;
  final Color cap;
  final double capWidth;
  final bool fromRight;

  @override
  void paint(Canvas canvas, Size size) {
    final bar = Offset.zero & size;
    canvas
      ..clipRect(bar)
      ..drawRect(bar, Paint()..color = track);
    final length = size.width * fraction * _progress.value;
    if (length <= 0) return;
    if (fromRight) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, length, size.height),
        Paint()..color = fill,
      )
      ..drawRect(
        Rect.fromLTWH(length - capWidth, 0, capWidth, size.height),
        Paint()..color = cap,
      );
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.track != track ||
      oldDelegate.fill != fill ||
      oldDelegate.cap != cap ||
      oldDelegate.fromRight != fromRight;
}

/// The sum of the stats: a thick rule, the word and the figure, which
/// counts up.
class StatTotal extends StatelessWidget {
  /// Creates the total.
  const new({
    required this.label,
    required this.value,
    required this.semanticLabel,
    this.delay = Duration.zero,
    super.key,
  });

  /// The word before the figure, like "Total".
  final String label;

  /// The sum.
  final int value;

  /// What a screen reader says: the word and the sum.
  final String semanticLabel;

  /// How long to wait before the figure starts to count.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final metrics = AppMetrics.of(context);
    final compact = metrics == AppMetrics.compact;
    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        margin: EdgeInsets.only(top: compact ? AppSpacing.s4 : AppSpacing.s10),
        padding: EdgeInsets.only(top: metrics.totalPadding),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colors.ink, width: metrics.totalRule),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(bottom: compact ? 0 : AppSpacing.s4),
                child: Text(
                  label.toUpperCase(),
                  style: text.totalLabel.copyWith(color: colors.ink),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.bottomEnd,
                child: CountUp(
                  value: value,
                  delay: delay,
                  style: text.totalValue.copyWith(color: colors.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
