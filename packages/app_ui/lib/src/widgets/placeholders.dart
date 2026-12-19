import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Makes every [Skeleton] under it pulse together, with one clock.
///
/// It hides its child for the first 150 ms, so a load that is faster than
/// that never flashes a placeholder. Under reduced motion the blocks stay
/// still (AC-M5).
class SkeletonPulse extends StatefulWidget {
  /// Creates the clock of the [Skeleton] blocks of [child].
  const new({required this.child, super.key});

  /// The placeholders, with the shape of what is loading.
  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with TickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: AppMotion.hold,
  )..forward();
  late final AnimationController _pulse = AnimationController(vsync: this);
  late final Animation<double> _eased = CurvedAnimation(
    parent: _pulse,
    curve: AppCurves.pulse,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = AppMotion.of(context);
    if (motion.reduced) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true, period: motion.pulse);
    }
  }

  @override
  void dispose() {
    _hold.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _hold,
    builder: (context, child) =>
        Visibility.maintain(visible: _hold.isCompleted, child: child!),
    child: _PulseScope(notifier: _eased, child: widget.child),
  );
}

class _PulseScope extends InheritedNotifier<Animation<double>> {
  const new({required super.notifier, required super.child});
}

/// A block that stands in for content that is loading.
///
/// It takes the color of a surface one step from the page and, under a
/// [SkeletonPulse], breathes toward the next step.
class Skeleton extends StatelessWidget {
  /// Creates a block of [width] by [height]. Without one of them, the block
  /// takes the room its parent gives it on that axis.
  const new({this.width, this.height, super.key});

  /// The width of the block.
  final double? width;

  /// The height of the block.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final pulse =
        context
            .dependOnInheritedWidgetOfExactType<_PulseScope>()
            ?.notifier
            ?.value ??
        0;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: ColoredBox(
          color:
              Color.lerp(colors.paperDim, colors.paperDeep, pulse) ??
              colors.paperDim,
        ),
      ),
    );
  }
}

/// The placeholder of a row of the list: a sprite, a number and a name.
class SkeletonRow extends StatelessWidget {
  /// Creates the placeholder of the row at [index], which only changes the
  /// width of its name so that the rows do not look like a table.
  const new({this.index = 0, super.key});

  /// The position of the row among its siblings.
  final int index;

  static const _nameWidths = [0.52, 0.68, 0.44, 0.6, 0.74, 0.48];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final metrics = AppMetrics.of(context);
    return Container(
      height: metrics.rowHeight,
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s8,
        end: AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.rule)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: metrics.sprite,
            child: Center(
              child: Skeleton(
                width: metrics.skeletonSprite,
                height: metrics.skeletonSprite,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: metrics.skeletonNumber, height: AppSpacing.s12),
                SizedBox(height: metrics.skeletonGap),
                FractionallySizedBox(
                  widthFactor: _nameWidths[index % _nameWidths.length],
                  child: Skeleton(height: metrics.skeletonName),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The placeholders of the data of a detail while it comes: two types, two
/// measures, the heading of the stats and the six stats, each as wide as
/// the data (AC-D2).
///
/// It pulses on its own clock and, like every placeholder, waits before it
/// shows. In a compact pane it takes the compact sizes.
class DataSkeleton extends StatelessWidget {
  /// Creates the placeholders.
  const new({super.key});

  static const _heading = 0.6;
  static const _stats = 6;

  @override
  Widget build(BuildContext context) {
    final metrics = AppMetrics.of(context);
    final compact = metrics == AppMetrics.compact;
    final gap = SizedBox(
      height: compact ? AppSpacing.blockCompact : AppSpacing.block,
    );
    final metric = Expanded(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Skeleton(
          width: metrics.skeletonMetric.width,
          height: metrics.skeletonMetric.height,
        ),
      ),
    );
    return SkeletonPulse(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Skeleton(width: metrics.skeletonChip, height: metrics.chipHeight),
              const SizedBox(width: AppSpacing.s8),
              Skeleton(width: metrics.skeletonChip, height: metrics.chipHeight),
            ],
          ),
          gap,
          Row(
            children: [
              metric,
              const SizedBox(width: AppSpacing.s16),
              metric,
            ],
          ),
          gap,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: _heading,
              child: Skeleton(height: metrics.labelGap + AppSpacing.s8),
            ),
          ),
          for (var index = 0; index < _stats; index++)
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: (metrics.statHeight - metrics.statTrack) / 2,
              ),
              child: Skeleton(height: metrics.statTrack),
            ),
        ],
      ),
    );
  }
}

/// The text that says that something is loading. It waits a second before
/// it shows: most loads end sooner and never need it.
///
/// Screen readers get it as a status. Under reduced motion it is there from
/// the start.
class LoadingLabel extends StatefulWidget {
  /// Creates a label that says [text].
  const new(this.text, {super.key});

  /// What the label says.
  final String text;

  @override
  State<LoadingLabel> createState() => _LoadingLabelState();
}

class _LoadingLabelState extends State<LoadingLabel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.patience + AppMotion.standard.quick,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      AppMotion.patience.inMilliseconds /
          (AppMotion.patience + AppMotion.standard.quick).inMilliseconds,
      1,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context).reduced) {
      _controller.value = 1;
    } else if (!_controller.isCompleted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FadeTransition(
      opacity: _opacity,
      child: Text(
        widget.text.toUpperCase(),
        style: AppTextStyles.of(context).captionMono
            .copyWith(color: AppColors.of(context).inkSoft),
      ),
    ),
  );
}

/// What a row or a poster shows when its image does not exist or failed:
/// a sign inside a dashed frame (AC-L13).
class SpritePlaceholder extends StatelessWidget {
  /// Creates the placeholder with [glyph] in its middle, like a question
  /// mark.
  const new({required this.glyph, super.key});

  /// The sign in the middle of the frame.
  final String glyph;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          painter: _DashedFramePainter(colors.rule),
          child: Center(
            child: Text(
              glyph,
              textScaler: TextScaler.noScaling,
              style: AppTextStyles.of(context).glyph
                  .copyWith(color: colors.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedFramePainter extends CustomPainter {
  const new(this._color);

  final Color _color;

  static const double _inset = 22 / 96;
  static const _dash = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = (Offset.zero & size).deflate(size.shortestSide * _inset);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.stroke
      ..color = _color;
    final outline = Path()..addRect(frame);
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash * 2) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedFramePainter oldDelegate) =>
      oldDelegate._color != _color;
}
