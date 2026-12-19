import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:flutter/widgets.dart';

/// How an [Entrance] brings its child in.
enum EntranceStyle {
  /// Rises a few pixels while it fades in: text and blocks.
  rise,

  /// Rises without fading. For the rows of the list, which never animate
  /// their opacity (G-U6).
  slide,

  /// Grows from a little smaller while it fades in: chips and motifs.
  pop,

  /// Only fades in.
  fade,
}

/// Brings its child in once, when it first appears.
///
/// The duration and the curve are the ones of a small entrance. With
/// [delay], several of them enter one after another. Under reduced motion
/// there is no delay and no movement: one fade of 150 ms (AC-M5).
class Entrance extends StatefulWidget {
  /// Brings [child] in after [delay].
  const new({
    required this.child,
    this.delay = Duration.zero,
    this.style = EntranceStyle.rise,
    this.duration,
    this.distance = AppMotion.rise,
    super.key,
  });

  /// What enters.
  final Widget child;

  /// How long to wait before the entrance starts.
  final Duration delay;

  /// How the child comes in.
  final EntranceStyle style;

  /// How long the entrance takes. Defaults to the one of a small entrance.
  final Duration? duration;

  /// How far, in logical pixels, a rise or a slide travels.
  final double distance;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  Animation<double> _progress = const AlwaysStoppedAnimation(1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = AppMotion.of(context);
    final delay = motion.reduced ? Duration.zero : widget.delay;
    final total = delay + (widget.duration ?? motion.base);
    _controller.duration = total;
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppCurves.enter,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppMotion.of(context).reduced
        ? EntranceStyle.fade
        : widget.style;
    final moved = switch (style) {
      EntranceStyle.rise || EntranceStyle.slide => AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, widget.distance * (1 - _progress.value)),
          child: child,
        ),
        child: widget.child,
      ),
      EntranceStyle.pop => ScaleTransition(
        scale: _progress.drive(Tween(begin: 0.8, end: 1)),
        child: widget.child,
      ),
      EntranceStyle.fade => widget.child,
    };
    return style == EntranceStyle.slide
        ? moved
        : FadeTransition(opacity: _progress, child: moved);
  }
}
