import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/fit_text.dart';
import 'package:app_ui/src/widgets/progress_rule.dart';
import 'package:material_ui/material_ui.dart';

/// The header of the list: the title in the display face, the counter of
/// what has been opened, an action and a thick rule.
///
/// When it first appears the title fades in and the rule draws itself from
/// left to right. While [busy] the rule sweeps.
class Masthead extends StatefulWidget {
  /// Creates the header.
  const new({
    required this.title,
    required this.counter,
    this.action,
    this.busy = false,
    this.entrance = true,
    super.key,
  });

  /// The title of the list.
  final String title;

  /// The line under the title: how many there are and how many have been
  /// opened (AC-L15).
  final String counter;

  /// The control at the end of the title, like the refresh button.
  final Widget? action;

  /// Whether the list is refreshing.
  final bool busy;

  /// Whether the header plays its entrance when it first appears.
  final bool entrance;

  @override
  State<Masthead> createState() => _MastheadState();
}

class _MastheadState extends State<Masthead>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard.slow,
  );
  bool _started = false;

  Animation<double> _part(Duration from, Duration length) => CurvedAnimation(
    parent: _controller,
    curve: Interval(
      from.inMilliseconds / AppMotion.standard.slow.inMilliseconds,
      (from + length).inMilliseconds / AppMotion.standard.slow.inMilliseconds,
      curve: AppCurves.enter,
    ),
  );

  late final Animation<double> _title = _part(
    Duration.zero,
    AppMotion.standard.emphasis,
  );
  late final Animation<double> _counter = _part(
    AppMotion.standard.quick,
    AppMotion.standard.base,
  );
  late final Animation<double> _rule = _part(
    Duration.zero,
    AppMotion.standard.slow,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.entrance && !AppMotion.of(context).reduced) {
      _controller.forward();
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
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final compact = AppDensity.isCompact(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.gutter,
        compact ? AppSpacing.s12 : AppSpacing.s20 + AppSpacing.s2,
        AppSpacing.gutter,
        compact ? AppSpacing.s4 : AppSpacing.s6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: FadeTransition(
                    opacity: _title,
                    child: FitText(
                      widget.title.toUpperCase(),
                      style: text.mastTitle.copyWith(color: colors.ink),
                    ),
                  ),
                ),
              ),
              if (widget.action case final action?)
                Transform.translate(
                  offset: const Offset(AppSpacing.s12, AppSpacing.s8),
                  child: action,
                ),
            ],
          ),
          SizedBox(height: compact ? AppSpacing.s6 : AppSpacing.s12),
          FadeTransition(
            opacity: _counter,
            child: Text(
              widget.counter.toUpperCase(),
              style: text.captionMono.copyWith(color: colors.inkSoft),
            ),
          ),
          SizedBox(height: compact ? AppSpacing.s8 : AppSpacing.s12),
          AnimatedBuilder(
            animation: _rule,
            builder: (context, child) => Transform.scale(
              scaleX: _rule.value,
              alignment: AlignmentDirectional.centerStart.resolve(
                Directionality.of(context),
              ),
              child: child,
            ),
            child: ProgressRule(busy: widget.busy),
          ),
        ],
      ),
    );
  }
}
