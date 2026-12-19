import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/fit_text.dart';
import 'package:app_ui/src/widgets/pressable.dart';
import 'package:material_ui/material_ui.dart';

/// A control that chooses one of a few options, like bars or radar.
///
/// Every option is 48 high and is drawn that tall. With [expand] the
/// control takes the whole width and splits it evenly among its options,
/// which is how it goes on a phone (G-U10).
class SegmentedSwitch<T> extends StatelessWidget {
  /// Creates the control.
  const new({
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
    this.expand = false,
    super.key,
  });

  /// The options, in order, each with the text it shows.
  final Map<T, String> options;

  /// The option that is chosen now.
  final T selected;

  /// Called with the option that was pressed, when it is not the chosen
  /// one.
  final ValueChanged<T> onChanged;

  /// What a screen reader says the control chooses.
  final String semanticLabel;

  /// Whether the control fills the width and shares it among the options.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final segments = [
      for (final MapEntry(key: option, value: label) in options.entries)
        _Segment(
          label: label,
          selected: option == selected,
          onPressed: () {
            if (option != selected) onChanged(option);
          },
        ),
    ];
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: colors.ink, width: AppSizes.outline),
        ),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // On its own each option keeps its width, and gives some up
              // only when the text is so large that they do not all fit.
              for (final segment in segments)
                if (expand)
                  Expanded(child: segment)
                else
                  Flexible(child: segment),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final metrics = AppMetrics.of(context);
    final motion = AppMotion.of(context);
    return Pressable(
      onPressed: onPressed,
      semanticLabel: label,
      selected: selected,
      ringInside: true,
      ringColor: selected ? colors.paper : colors.ink,
      builder: (context, states) => AnimatedContainer(
        duration: motion.fast,
        constraints: BoxConstraints(minWidth: metrics.segmentMinWidth),
        padding: EdgeInsets.symmetric(
          horizontal: metrics.segmentPadding,
          vertical: AppSpacing.s8,
        ),
        color: selected
            ? colors.ink
            : states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.pressed)
            ? colors.paperDim
            : colors.paper.withValues(alpha: 0),
        // As wide as its label when the option is on its own, and in the
        // middle of its share when the control fills the width.
        child: Center(
          widthFactor: 1,
          child: FitText(
            label.toUpperCase(),
            alignment: Alignment.center,
            style: AppTextStyles.of(context).segment
                .copyWith(color: selected ? colors.paper : colors.ink),
          ),
        ),
      ),
    );
  }
}
