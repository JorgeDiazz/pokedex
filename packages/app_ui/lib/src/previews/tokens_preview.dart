import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

/// The neutral colors and the colors of the 18 types.
@ThemedPreview(name: 'Colors', group: 'Tokens')
Widget colorsPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final neutrals = {
      'paper': colors.paper,
      'paperDim': colors.paperDim,
      'paperDeep': colors.paperDeep,
      'rule': colors.rule,
      'inkSoft': colors.inkSoft,
      'ink': colors.ink,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Three to a row, so that each name fits at the least size of text.
        for (final row in [neutrals.entries.take(3), neutrals.entries.skip(3)])
          Row(
            children: [
              for (final MapEntry(key: name, value: color) in row)
                Expanded(
                  child: Container(
                    height: AppSpacing.s48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(color: colors.rule),
                    ),
                    child: FitText(
                      name,
                      alignment: Alignment.center,
                      style: text.keyCap.copyWith(
                        color: contrastRatio(color, colors.ink) > 4.5
                            ? colors.ink
                            : colors.paper,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.s16),
        for (final type in AppType.values)
          Row(
            children: [
              for (final (background, foreground) in [
                (palette[type].accent, palette[type].onAccent),
                (palette[type].field, palette[type].onField),
              ])
                Expanded(
                  child: Container(
                    height: AppSpacing.s28,
                    alignment: Alignment.center,
                    color: background,
                    child: Text(
                      type.name.toUpperCase(),
                      style: text.caption.copyWith(color: foreground),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  },
);

/// The type scale: one line per role.
@ThemedPreview(name: 'Typography', group: 'Tokens')
Widget typographyPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    final samples = {
      'Pokédex': text.mastTitle,
      'Charizard': text.heroName,
      'Bulbasaur': text.rowName,
      'Total 534': text.totalLabel,
      'Fuego': text.chip,
      'Reintentar': text.button,
      'Solar Power': text.ability,
      'El servidor respondió con un error.': text.body,
      'Ataque especial': text.statLabel,
      'ESTADÍSTICAS BASE': text.label,
      '1351 POKÉMON · 8 DE 1351 ABIERTOS': text.captionMono,
      '#0006': text.rowNumber,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final MapEntry(key: sample, value: style) in samples.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s12),
            child: FitText(sample, style: style.copyWith(color: colors.ink)),
          ),
      ],
    );
  },
);
