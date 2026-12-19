import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_type_palette.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// The chip of a type: its name over its color.
///
/// The name is always written, so the type never depends on color alone,
/// and it is drawn in the text color of that same type (AC-U4).
class TypeChip extends StatelessWidget {
  /// Creates the chip of the type that [colors] belongs to.
  const new({required this.label, required this.colors, super.key});

  /// The name of the type, already translated.
  final String label;

  /// The colors of the type.
  final TypeColors colors;

  @override
  Widget build(BuildContext context) {
    final metrics = AppMetrics.of(context);
    return Container(
      constraints: BoxConstraints(minHeight: metrics.chipHeight),
      padding: EdgeInsets.symmetric(
        horizontal: metrics.chipPadding,
        vertical: AppSpacing.s4,
      ),
      color: colors.accent,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label.toUpperCase(),
              style: AppTextStyles.of(context).chip
                  .copyWith(color: colors.onAccent),
            ),
          ),
        ],
      ),
    );
  }
}
