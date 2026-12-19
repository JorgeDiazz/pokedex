import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

/// The poster of a detail with its two types and its artwork.
@ThemedPreview(name: 'Poster', group: 'Detail')
Widget posterPreview() => PreviewFrame(
  height: Poster.heightFor(844) + Poster.overhang + AppSpacing.s8,
  padding: const EdgeInsets.only(bottom: Poster.overhang + AppSpacing.s8),
  builder: (context, palette) => Stack(
    children: [
      Poster(
        number: '#0006',
        ghost: '0006',
        name: 'Charizard',
        primary: palette[AppType.fire],
        secondary: palette[AppType.flying],
        sprite: PreviewSprite(color: palette[AppType.fire].accent),
        artwork: PreviewSprite(color: palette[AppType.fire].accent),
        artworkSemanticLabel: 'Ilustración oficial de Charizard',
      ),
      PosterBar(
        title: '#0006 Charizard',
        collapsed: false,
        primary: palette[AppType.fire],
        secondary: palette[AppType.flying],
        leading: AppIconButton(
          icon: AppIcons.back,
          semanticLabel: 'Volver al listado',
          color: PosterBar.foregroundOf(context, palette[AppType.fire]),
          onPressed: () {},
        ),
      ),
    ],
  ),
);

/// The place of the artwork alone, settled, with what screen readers say
/// of it written under it.
@ThemedPreview(name: 'Poster artwork', group: 'Detail')
Widget posterArtPreview() => PreviewFrame(
  width: 240,
  builder: (context, palette) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AspectRatio(
        aspectRatio: 1,
        child: PosterArt(
          sprite: PreviewSprite(color: palette[AppType.fire].accent),
          artwork: null,
          semanticLabel: 'Ilustración oficial de Charizard',
          dissolve: const AlwaysStoppedAnimation(0),
          settle: const AlwaysStoppedAnimation(1),
          shadow: AppColors.of(context).ink,
        ),
      ),
      Text(
        'Ilustración oficial de Charizard',
        style: AppTextStyles.of(context).label
            .copyWith(color: AppColors.of(context).inkSoft),
      ),
    ],
  ),
);

/// The poster while the detail loads: the number is there from the first
/// instant, the field has no color yet and the data are placeholders.
@ThemedPreview(name: 'Poster loading', group: 'Detail')
Widget posterLoadingPreview() => PreviewFrame(
  builder: (context, palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 400,
        child: Poster(
          number: '#0025',
          ghost: '0025',
          name: 'Pikachu',
          sprite: PreviewSprite(color: AppColors.of(context).inkSoft),
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          Poster.overhang + AppSpacing.s28,
          AppSpacing.gutter,
          AppSpacing.s28,
        ),
        child: DataSkeleton(),
      ),
    ],
  ),
);

/// The poster at the side of a pane that is wider than tall.
@ThemedPreview(name: 'Poster landscape', group: 'Detail')
Widget posterLandscapePreview() => PreviewFrame(
  width: 396,
  height: 520,
  builder: (context, palette) => Poster(
    number: '#0130',
    ghost: '0130',
    name: 'Gyarados',
    landscape: true,
    primary: palette[AppType.water],
    secondary: palette[AppType.flying],
    artwork: PreviewSprite(color: palette[AppType.water].accent),
  ),
);

/// The bar of a detail: over the poster, and collapsed with and without
/// the colors of the types.
@ThemedPreview(name: 'Poster bar', group: 'Detail')
Widget posterBarPreview() => PreviewFrame(
  builder: (context, palette) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (collapsed, primary, secondary) in [
        (false, null, null),
        (true, null, null),
        (true, palette[AppType.fire], palette[AppType.flying]),
        (true, palette[AppType.electric], null),
      ]) ...[
        PosterBar(
          title: '#0006 Charizard',
          collapsed: collapsed,
          primary: primary,
          secondary: secondary,
          leading: AppIconButton(
            icon: AppIcons.back,
            semanticLabel: 'Volver al listado',
            color: PosterBar.foregroundOf(context, primary),
            onPressed: () {},
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
      ],
    ],
  ),
);

/// The blocks of data of a detail: types, measures and abilities.
@ThemedPreview(name: 'Detail data', group: 'Detail')
Widget detailDataPreview() => const PreviewFrame(
  padding: EdgeInsets.all(AppSpacing.gutter),
  builder: _data,
);

/// The blocks of data of a detail with little height.
@ThemedPreview(name: 'Compact detail data', group: 'Detail')
Widget compactDetailDataPreview() => const PreviewFrame(
  compact: true,
  padding: EdgeInsets.all(AppSpacing.gutterCompact),
  builder: _data,
);

Widget _data(BuildContext context, AppTypePalette palette) {
  final metrics = AppMetrics.of(context);
  final compact = AppDensity.isCompact(context);
  final gap = SizedBox(height: compact ? AppSpacing.s12 : AppSpacing.block);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const SectionLabel('Tipo'),
      SizedBox(height: metrics.labelGap),
      Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: [
          TypeChip(label: 'Fuego', colors: palette[AppType.fire]),
          TypeChip(label: 'Volador', colors: palette[AppType.flying]),
          TypeChip(label: 'Siniestro', colors: palette[AppType.dark]),
        ],
      ),
      gap,
      const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Metric(label: 'Altura', value: '1,7', unit: 'm'),
          ),
          SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Metric(label: 'Peso', value: '90,5', unit: 'kg'),
          ),
        ],
      ),
      gap,
      const SectionLabel('Habilidades'),
      SizedBox(height: metrics.labelGap),
      const Wrap(
        spacing: AppSpacing.s20 + AppSpacing.s2,
        runSpacing: AppSpacing.s6,
        children: [
          Ability(name: 'Blaze'),
          Ability(name: 'Solar Power', tag: 'oculta'),
        ],
      ),
    ],
  );
}
