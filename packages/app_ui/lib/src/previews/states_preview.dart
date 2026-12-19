import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

/// The state of a load that failed.
@ThemedPreview(name: 'Failure state', group: 'States')
Widget failureStatePreview() => PreviewFrame(
  builder: (context, palette) => StateBlock(
    motif: StateMotifKind.failure,
    motifText: '#',
    title: 'No pudimos cargar la Pokédex',
    body:
        'El servidor respondió con un error. Vuelve a intentarlo en un '
        'momento.',
    action: AppButton(label: 'Reintentar', onPressed: () {}),
  ),
);

/// The state of a list with nothing to show.
@ThemedPreview(name: 'Empty state', group: 'States')
Widget emptyStatePreview() => PreviewFrame(
  builder: (context, palette) => StateBlock(
    motif: StateMotifKind.empty,
    motifText: '#0000',
    title: 'Aquí todavía no hay nada',
    body:
        'No hay conexión y este dispositivo aún no tiene datos guardados. '
        'Conéctate y vuelve a intentarlo.',
    action: AppButton(label: 'Reintentar', onPressed: () {}),
  ),
);

/// The state of a number that does not exist.
@ThemedPreview(name: 'Not found state', group: 'States')
Widget notFoundStatePreview() => PreviewFrame(
  builder: (context, palette) => StateBlock(
    motif: StateMotifKind.notFound,
    motifText: '#99999',
    title: 'Ese Pokémon no existe',
    body: 'No hay ninguna entrada con ese número en el índice.',
    action: AppButton(label: 'Volver al listado', onPressed: () {}),
  ),
);

/// The state of a detail that is not saved, without connection: the
/// silhouette of its sprite sits behind.
@ThemedPreview(name: 'Offline state', group: 'States')
Widget offlineStatePreview() => PreviewFrame(
  builder: (context, palette) => StateBlock(
    motif: StateMotifKind.offline,
    motifText: '#',
    title: 'Sin conexión',
    body:
        'Gengar todavía no está guardado en este dispositivo. Los que ya '
        'abriste llevan una marca en la lista.',
    backdrop: Silhouette(
      child: PreviewSprite(color: AppColors.of(context).ink),
    ),
    action: AppButton(label: 'Reintentar', onPressed: () {}),
  ),
);

/// The motifs of the four states, on their own.
@ThemedPreview(name: 'State motifs', group: 'States')
Widget stateMotifsPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      StateMotif(kind: StateMotifKind.failure, text: '#', size: 72),
      StateMotif(kind: StateMotifKind.empty, text: '#0000', size: 72),
      StateMotif(kind: StateMotifKind.notFound, text: '#0152', size: 72),
      StateMotif(kind: StateMotifKind.offline, text: '#', size: 72),
    ],
  ),
);

const _hints = <CoverHint>[
  (keys: ['Tab', '↑', '↓'], action: 'recorrer'),
  (keys: ['Enter'], action: 'abrir'),
  (keys: ['Esc'], action: 'cerrar'),
];

/// The cover of the right pane while nothing is selected.
@ThemedPreview(name: 'Cover', group: 'States')
Widget coverPreview() => PreviewFrame(
  width: 880,
  height: 640,
  builder: (context, palette) => const Cover(
    kicker: 'Índice nacional',
    first: '0001',
    last: '1351',
    title: 'Elige un Pokémon',
    hints: _hints,
  ),
);

/// The cover while it previews the row under the pointer.
@ThemedPreview(name: 'Cover previewing a row', group: 'States')
Widget coverPreviewingPreview() => PreviewFrame(
  width: 880,
  height: 640,
  builder: (context, palette) => Cover(
    kicker: 'Vista previa',
    first: '0006',
    last: '1351',
    title: 'Charizard',
    hints: _hints,
    sprite: PreviewSprite(color: palette[AppType.fire].accent),
  ),
);

/// A key of the keyboard hints.
@ThemedPreview(name: 'Key cap', group: 'States')
Widget keyCapPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => const Wrap(
    spacing: AppSpacing.s6,
    children: [KeyCap('Tab'), KeyCap('↑'), KeyCap('Esc')],
  ),
);
