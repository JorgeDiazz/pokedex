import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:material_ui/material_ui.dart';

/// A thick rule that becomes a loader: while [busy], a stretch of it sweeps
/// from left to right.
///
/// It is the line under the list header, which sweeps while the list
/// refreshes, and the line of the footer while the next page loads. As a
/// loader, it keeps moving under reduced motion (AC-M4).
class ProgressRule extends StatefulWidget {
  /// Creates the rule.
  const new({this.busy = false, this.faint = false, super.key});

  /// Whether something is loading.
  final bool busy;

  /// Whether the rule itself is pale and what sweeps is ink: the footer.
  /// Otherwise the rule is ink and a gap sweeps over it: the header.
  final bool faint;

  @override
  State<ProgressRule> createState() => _ProgressRuleState();
}

class _ProgressRuleState extends State<ProgressRule>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard.pulse,
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ProgressRule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busy != oldWidget.busy) _sync();
  }

  void _sync() {
    if (widget.busy) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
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
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size(double.infinity, AppSizes.rule),
        painter: _RulePainter(
          _controller,
          line: widget.faint ? colors.paperDeep : colors.ink,
          sweep: widget.faint ? colors.ink : colors.paper,
          busy: widget.busy,
        ),
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  new(
    this._progress, {
    required this.line,
    required this.sweep,
    required this.busy,
  }) : super(repaint: _progress);

  final Animation<double> _progress;
  final Color line;
  final Color sweep;
  final bool busy;

  /// The part of the rule that the sweeping stretch covers.
  static const _stretch = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Offset.zero & size;
    canvas.drawRect(rule, Paint()..color = line);
    if (!busy) return;
    final width = size.width * _stretch;
    final center =
        size.width * (AppCurves.move.transform(_progress.value) * 2 - 0.5);
    canvas
      ..clipRect(rule)
      ..drawRect(
        Rect.fromCenter(
          center: Offset(center, size.height / 2),
          width: width,
          height: size.height,
        ),
        Paint()..color = sweep,
      );
  }

  @override
  bool shouldRepaint(_RulePainter oldDelegate) =>
      oldDelegate.line != line ||
      oldDelegate.sweep != sweep ||
      oldDelegate.busy != busy;
}
