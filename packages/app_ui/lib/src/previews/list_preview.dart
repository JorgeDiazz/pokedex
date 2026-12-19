import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

/// The header of the list with its counter of opened entries.
@ThemedPreview(name: 'Masthead', group: 'List')
Widget mastheadPreview() => PreviewFrame(
  builder: (context, palette) => Masthead(
    title: 'Pokédex',
    counter: '1351 Pokémon · 8 de 1351 abiertos',
    entrance: false,
    action: AppIconButton(
      icon: AppIcons.refresh,
      semanticLabel: 'Actualizar lista',
      onPressed: () {},
    ),
  ),
);

/// The rows of the list in each of their states.
@ThemedPreview(name: 'Entry rows', group: 'List')
Widget entryRowsPreview() => PreviewFrame(
  builder: (context, palette) =>
      Column(mainAxisSize: MainAxisSize.min, children: _rows(palette)),
);

List<Widget> _rows(AppTypePalette palette) => [
  EntryRow(
    number: '#0001',
    name: 'Bulbasaur',
    semanticLabel: 'Bulbasaur, número 1, guardado',
    sprite: PreviewSprite(color: palette[AppType.grass].accent),
    mark: palette[AppType.grass],
    secondMark: palette[AppType.poison],
    onPressed: () {},
  ),
  EntryRow(
    number: '#0002',
    name: 'Ivysaur',
    semanticLabel: 'Ivysaur, número 2',
    sprite: PreviewSprite(color: palette[AppType.grass].accent),
    onPressed: () {},
  ),
  EntryRow(
    number: '#0004',
    name: 'Charmander',
    semanticLabel: 'Charmander, número 4, guardado',
    sprite: PreviewSprite(color: palette[AppType.fire].accent),
    mark: palette[AppType.fire],
    onPressed: () {},
  ),
  EntryRow(
    number: '#0006',
    name: 'Charizard',
    semanticLabel: 'Charizard, número 6, guardado',
    sprite: PreviewSprite(color: palette[AppType.fire].accent),
    mark: palette[AppType.fire],
    secondMark: palette[AppType.flying],
    selected: true,
    onPressed: () {},
  ),
  EntryRow(
    number: '#0007',
    name: 'Squirtle',
    semanticLabel: 'Squirtle, número 7',
    sprite: PreviewSprite(color: palette[AppType.water].accent),
    selected: true,
    onPressed: () {},
  ),
  EntryRow(
    number: '#10001',
    name: 'Deoxys Attack',
    semanticLabel: 'Deoxys Attack, número 10001',
    sprite: const SpritePlaceholder(glyph: '?'),
    onPressed: () {},
  ),
];

/// The foot of the list: a page that failed, no connection and the end.
@ThemedPreview(name: 'List footers', group: 'List')
Widget listFootersPreview() => PreviewFrame(
  padding: const EdgeInsets.only(bottom: AppSpacing.s28),
  builder: (context, palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      FooterNote(
        message:
            'No se pudo cargar la página siguiente. El servidor respondió '
            'con un error.',
        action: AppButton(
          label: 'Reintentar',
          variant: AppButtonVariant.outlined,
          onPressed: () {},
        ),
      ),
      FooterNote(
        message: 'Hace falta conexión para cargar más.',
        action: AppButton(
          label: 'Reintentar',
          variant: AppButtonVariant.outlined,
          onPressed: () {},
        ),
      ),
      const ListEnd(label: 'Fin de la lista', count: '1351'),
    ],
  ),
);

/// The list while it loads: the header sweeping, placeholder rows and the
/// footer of the next page.
@ThemedPreview(name: 'List loading', group: 'List')
Widget listLoadingPreview() => PreviewFrame(
  padding: const EdgeInsets.only(bottom: AppSpacing.s28),
  builder: (context, palette) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Masthead(
        title: 'Pokédex',
        counter: 'Índice nacional',
        busy: true,
        entrance: false,
      ),
      SkeletonPulse(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SkeletonRow(),
            SkeletonRow(index: 1),
            SkeletonRow(index: 2),
          ],
        ),
      ),
      ProgressRule(busy: true, faint: true),
      FooterNote(message: 'Cargando 21–40 de 1351'),
      Padding(
        padding: EdgeInsets.all(AppSpacing.gutter),
        child: Row(
          children: [
            Skeleton(width: 104, height: 38),
            SizedBox(width: AppSpacing.s8),
            LoadingLabel('Cargando…'),
          ],
        ),
      ),
    ],
  ),
);

/// The notice of no connection.
@ThemedPreview(name: 'Connection notice', group: 'List')
Widget connectionNoticePreview() => PreviewFrame(
  builder: (context, palette) => const ConnectionNotice(
    visible: true,
    message: 'Sin conexión · mostrando datos guardados',
  ),
);

/// The notice of a storage that keeps nothing.
@ThemedPreview(name: 'Storage notice', group: 'List')
Widget storageNoticePreview() => PreviewFrame(
  builder: (context, palette) => const ConnectionNotice(
    visible: true,
    icon: AppIcons.unsaved,
    message:
        'Este dispositivo no puede guardar datos · nada se conserva al cerrar '
        'la app',
  ),
);

/// The list with little height: a phone on its side.
@ThemedPreview(name: 'Compact list', group: 'List')
Widget compactListPreview() => PreviewFrame(
  compact: true,
  builder: (context, palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      const ConnectionNotice(
        visible: true,
        message: 'Sin conexión · mostrando datos guardados',
      ),
      const Masthead(
        title: 'Pokédex',
        counter: '1351 Pokémon · 8 de 1351 abiertos',
        entrance: false,
      ),
      ..._rows(palette).take(4),
      const SkeletonRow(),
    ],
  ),
);
