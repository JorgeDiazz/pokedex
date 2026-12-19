import 'dart:math' as math;

import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_density.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:app_ui/src/widgets/fit_text.dart';
import 'package:material_ui/material_ui.dart';

/// A hint of the cover: the keys to press and what they do.
typedef CoverHint = ({List<String> keys, String action});

/// The cover of the right pane while nothing is selected: the range of
/// numbers as two giant lines, an invitation and the keyboard shortcuts
/// (AC-R3).
///
/// With [sprite] it previews the row under the pointer or the focus: its
/// number takes the first line, solid, and its image shows at the side.
class Cover extends StatelessWidget {
  /// Creates the cover.
  const new({
    required this.kicker,
    required this.first,
    required this.last,
    required this.title,
    this.hints = const [],
    this.sprite,
    super.key,
  });

  /// The small line at the top.
  final String kicker;

  /// The first giant line: the first number of the range, in outline, or
  /// the number being previewed, solid.
  final String first;

  /// The second giant line: the last number of the range. It hides during
  /// a preview.
  final String last;

  /// The invitation, or the name being previewed.
  final String title;

  /// The keyboard shortcuts.
  final List<CoverHint> hints;

  /// The image of the row being previewed, if any.
  final Widget? sprite;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final compact = AppDensity.isCompact(context);
    final preview = sprite != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final numeral = text.numeral.copyWith(
          fontSize: math.min(size.height * 0.41, size.width * 0.4),
          height: 0.83,
          letterSpacing: 0,
        );
        final hollow = numeral.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.stroke
            ..color = colors.ink,
        );
        final solid = numeral.copyWith(color: colors.ink);
        return ClipRect(
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: size.width * 0.05,
                  vertical: size.height * 0.05,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      kicker.toUpperCase(),
                      style: text.captionMono.copyWith(color: colors.inkSoft),
                    ),
                    // The numerals are drawing: when large text leaves them
                    // less room, they shrink instead of pushing the rest
                    // out of the pane.
                    Flexible(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: ExcludeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final (line, style) in [
                                  (first, preview ? solid : hollow),
                                  (last, solid),
                                ])
                                  Visibility.maintain(
                                    visible: !preview || line == first,
                                    child: Text(
                                      line,
                                      style: style,
                                      textScaler: TextScaler.noScaling,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          header: true,
                          child: FitText(
                            title.toUpperCase(),
                            style: text.stateTitle.copyWith(
                              fontSize: (size.height * 0.09).clamp(
                                AppTextStyles.coverTitle.smallest,
                                AppTextStyles.coverTitle.largest,
                              ),
                              height: 0.9,
                              color: colors.ink,
                            ),
                          ),
                        ),
                        if (!compact && hints.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s12),
                          Wrap(
                            spacing: AppSpacing.s12 + AppSpacing.s2,
                            runSpacing: AppSpacing.s6,
                            children: [for (final hint in hints) _Hint(hint)],
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (sprite case final sprite?)
                PositionedDirectional(
                  end: size.width * 0.04,
                  bottom: size.height * 0.11,
                  width: [
                    AppSizes.coverSprite,
                    size.width * 0.46,
                    size.height * 0.52,
                  ].reduce(math.min),
                  child: ExcludeSemantics(
                    child: AspectRatio(aspectRatio: 1, child: sprite),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const new(this.hint);

  final CoverHint hint;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Wrap(
        spacing: AppSpacing.s6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final key in hint.keys) KeyCap(key),
          Text(
            hint.action,
            style: AppTextStyles.of(context).hint
                .copyWith(color: colors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// A key of the keyboard, drawn as an outlined cap.
class KeyCap extends StatelessWidget {
  /// Creates the cap of the key that [label] names.
  const new(this.label, {super.key});

  /// What is written on the key.
  final String label;

  static const _side = 26.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: _side, minHeight: _side),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.keyCap),
      decoration: BoxDecoration(
        border: Border.all(color: colors.ink, width: AppSizes.stroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTextStyles.of(context).keyCap.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}
