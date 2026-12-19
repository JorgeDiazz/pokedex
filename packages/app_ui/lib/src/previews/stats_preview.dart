import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

const _names = [
  'PS',
  'Ataque',
  'Defensa',
  'Ataque especial',
  'Defensa especial',
  'Velocidad',
];

/// The order of the axes of the radar, clockwise from the top: the two
/// special stats go opposite their physical ones.
const _radarOrder = [0, 1, 2, 5, 4, 3];

Widget _bars(BuildContext context, AppTypePalette palette, List<int> stats) {
  final stagger = AppMotion.of(context).statStagger;
  final total = stats.reduce((sum, value) => sum + value);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, value) in stats.indexed)
        StatBar(
          label: _names[index],
          value: value,
          color: palette[AppType.fire].accent,
          semanticLabel: '${_names[index]}, $value de 255',
          delay: stagger * index,
        ),
      StatTotal(
        label: 'Total',
        value: total,
        semanticLabel: 'Total, $total',
        delay: stagger * stats.length,
      ),
    ],
  );
}

Widget _radar(
  AppTypePalette palette,
  List<int> stats, {
  AppType first = AppType.fire,
  AppType? second = AppType.flying,
}) {
  final total = stats.reduce((sum, value) => sum + value);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      StatRadar(
        axes: [
          for (final index in _radarOrder)
            RadarAxis(
              label: _names[index],
              value: stats[index],
              semanticLabel:
                  '${_names[index]}, ${stats[index]}'
                  '${stats[index] > 150 ? ', supera la escala' : ''}',
            ),
        ],
        primary: palette[first],
        secondary: second == null ? null : palette[second],
        infoLabel: 'Cómo leer el radar',
        scaleTitle: 'Escala del radar',
        ringLabels: const ['línea interior', 'línea media', 'borde'],
        overScaleNote: 'supera 150',
        tipClearance: 0,
      ),
      StatTotal(label: 'Total', value: total, semanticLabel: 'Total, $total'),
    ],
  );
}

/// The six stats as bars, with their total.
@ThemedPreview(name: 'Stat bars', group: 'Stats')
Widget statBarsPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) =>
      _bars(context, palette, const [78, 84, 78, 109, 85, 100]),
);

/// The six stats as a radar, with their total.
@ThemedPreview(name: 'Stat radar', group: 'Stats')
Widget statRadarPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) =>
      _radar(palette, const [78, 84, 78, 109, 85, 100]),
);

/// A radar with a value past its outer ring.
@ThemedPreview(name: 'Stat radar over the scale', group: 'Stats')
Widget statRadarOverScalePreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => _radar(
    palette,
    const [106, 110, 90, 154, 90, 130],
    first: AppType.psychic,
    second: null,
  ),
);

/// Bars and radar with little height.
@ThemedPreview(name: 'Compact stats', group: 'Stats')
Widget compactStatsPreview() => PreviewFrame(
  compact: true,
  padding: const EdgeInsets.all(AppSpacing.gutterCompact),
  builder: (context, palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _bars(context, palette, const [78, 84, 78, 109, 85, 100]),
      const SizedBox(height: AppSpacing.s16),
      _radar(palette, const [78, 84, 78, 109, 85, 100]),
    ],
  ),
);
