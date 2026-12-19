import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// The heading of a block of the detail: small, spaced and in capitals.
class SectionLabel extends StatelessWidget {
  /// Creates the heading.
  const new(this.text, {super.key});

  /// What the heading says.
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: AppTextStyles.of(context).label
          .copyWith(color: AppColors.of(context).inkSoft),
    ),
  );
}

/// A measure in large figures with its unit: the height or the weight.
///
/// Screen readers get the heading, the figure and the unit as one phrase.
class Metric extends StatelessWidget {
  /// Creates the measure.
  const new({
    required this.label,
    required this.value,
    required this.unit,
    super.key,
  });

  /// What is measured, like "Height".
  final String label;

  /// The figure as it is shown, like `1,7`.
  final String value;

  /// The unit after the figure, like `m`.
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final compact = AppDensity.isCompact(context);
    final figure = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: value,
              style: text.metricValue.copyWith(color: colors.ink),
            ),
            TextSpan(
              text: ' $unit',
              style: text.metricUnit.copyWith(color: colors.inkSoft),
            ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
    return MergeSemantics(
      child: compact
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SectionLabel(label),
                const SizedBox(width: AppSpacing.s6),
                Flexible(child: figure),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SectionLabel(label),
                SizedBox(height: AppMetrics.of(context).labelGap),
                figure,
              ],
            ),
    );
  }
}

/// The name of an ability, with an outlined tag after it when it has one,
/// like the tag of a hidden ability.
class Ability extends StatelessWidget {
  /// Creates the ability [name], tagged with [tag] if it is given.
  const new({required this.name, this.tag, super.key});

  /// The name of the ability, as it is shown.
  final String name;

  /// A word about the ability, like "hidden".
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    return MergeSemantics(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s4,
        children: [
          Text(name, style: text.ability.copyWith(color: colors.ink)),
          if (tag case final tag?)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s6,
                vertical: AppSpacing.s2,
              ),
              decoration: BoxDecoration(
                border: Border.all(
                  color: colors.inkSoft,
                  width: AppSizes.outline,
                ),
              ),
              child: Text(
                tag.toUpperCase(),
                style: text.tag.copyWith(color: colors.inkSoft),
              ),
            ),
        ],
      ),
    );
  }
}
