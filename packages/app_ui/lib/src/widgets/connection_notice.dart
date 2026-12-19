import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/app_icon.dart';
import 'package:material_ui/material_ui.dart';

/// The notice over the list that says that there is no connection, or that
/// it came back.
///
/// It comes in pushing the content down and goes out shrinking. Under
/// reduced motion it only fades. Screen readers hear its [message] when it
/// appears and when it changes (AC-O1, AC-R9).
class ConnectionNotice extends StatefulWidget {
  /// Creates the notice. It takes no room until it is [visible].
  ///
  /// [icon] says what the notice is about: the connection, unless another
  /// is given, such as the storage that keeps nothing.
  const new({
    required this.visible,
    required this.message,
    this.icon = AppIcons.offline,
    super.key,
  });

  /// Whether the notice shows.
  final bool visible;

  /// What the notice says.
  final String message;

  /// What the notice is about, drawn before its [message].
  final AppIcons icon;

  @override
  State<ConnectionNotice> createState() => _ConnectionNoticeState();
}

class _ConnectionNoticeState extends State<ConnectionNotice>
    with SingleTickerProviderStateMixin {
  static const _iconSize = 18.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.visible ? 1 : 0,
  );
  late final Animation<double> _size = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.enter,
    reverseCurve: AppCurves.exit.flipped,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.3, 1),
  );

  @override
  void didUpdateWidget(ConnectionNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    final motion = AppMotion.of(context);
    if (widget.visible) {
      _controller.animateTo(1, duration: motion.base);
    } else {
      _controller.animateBack(0, duration: motion.quick);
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
    final metrics = AppMetrics.of(context);
    final reduced = AppMotion.of(context).reduced;
    final notice = ColoredBox(
      color: colors.ink,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: metrics.noticePadding,
        ),
        child: FadeTransition(
          opacity: reduced ? _controller : _opacity,
          child: Row(
            children: [
              AppIcon(widget.icon, size: _iconSize, color: colors.paper),
              const SizedBox(width: AppSpacing.s10),
              Expanded(
                child: Text(
                  widget.message,
                  style: AppTextStyles.of(context).notice
                      .copyWith(color: colors.paper),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => _controller.isDismissed
            ? const SizedBox(width: double.infinity)
            : child!,
        child: reduced
            ? notice
            : SizeTransition(
                sizeFactor: _size,
                alignment: Alignment.topCenter,
                child: notice,
              ),
      ),
    );
  }
}
