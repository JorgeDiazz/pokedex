import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A message at the foot of the list, with an optional action next to it:
/// the next page is loading, it failed, or it needs a connection.
///
/// Screen readers hear it when it appears (AC-R9).
class FooterNote extends StatelessWidget {
  /// Creates the note.
  const new({required this.message, this.action, super.key});

  /// What happened and what to do.
  final String message;

  /// The control next to the message, like the retry button.
  final Widget? action;

  /// The least width the message keeps next to its action. With less, the
  /// action goes under it.
  static const _messageMinWidth = 180.0;

  /// The width that is set aside for the action when deciding.
  static const _actionWidth = 120.0;
  static const double _gap = AppSpacing.s12 + AppSpacing.s2;

  @override
  Widget build(BuildContext context) {
    final text = Semantics(
      liveRegion: true,
      child: Text(
        message.toUpperCase(),
        style: AppTextStyles.of(context).caption
            .copyWith(color: AppColors.of(context).inkSoft),
      ),
    );
    final action = this.action;
    final needed =
        MediaQuery.textScalerOf(context)
            .scale(_messageMinWidth + _actionWidth) +
        _gap;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.gutter,
        AppSpacing.s16 + AppSpacing.s2,
        AppSpacing.gutter,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => action == null
            ? Align(alignment: AlignmentDirectional.centerStart, child: text)
            : constraints.maxWidth >= needed
            ? Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: _gap),
                  action,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  text,
                  const SizedBox(height: AppSpacing.s12),
                  action,
                ],
              ),
      ),
    );
  }
}

/// The mark at the end of the list: a thick rule, a few words and the
/// number of entries (AC-L11).
class ListEnd extends StatelessWidget {
  /// Creates the mark.
  const new({required this.label, required this.count, super.key});

  /// What the mark says, like "End of the list".
  final String label;

  /// How many entries the list has, as it is shown.
  final String count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppTextStyles.of(context).listEnd.copyWith(color: colors.ink);
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.gutter,
        AppSpacing.s20,
        AppSpacing.gutter,
        0,
      ),
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.ink, width: AppSizes.rule),
        ),
      ),
      child: MergeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.s12,
          children: [
            Text(label.toUpperCase(), style: style),
            Text(count, style: style),
          ],
        ),
      ),
    );
  }
}
