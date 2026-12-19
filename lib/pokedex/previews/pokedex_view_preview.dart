import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:app_ui/previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Every preview of the list, by name: the Widget Previewer finds them by
/// their annotation, and the tests draw each one in both themes (AC-E7).
const Map<String, Widget Function()> pokedexViewPreviews = {
  'list': listPreview,
  'loading': listLoadingPreview,
  'next_page_loading': nextPageLoadingPreview,
  'next_page_failed': nextPageFailedPreview,
  'next_page_needs_connection': nextPageNeedsConnectionPreview,
  'list_end': listEndPreview,
  'refreshing': refreshingPreview,
  'refresh_failed': refreshFailedPreview,
  'list_failure': listFailurePreview,
  'list_empty_offline': listEmptyOfflinePreview,
  'list_empty_no_results': listEmptyNoResultsPreview,
  'compact_list': compactListPreview,
};

/// Every state of the list that has a preview, by name, to draw it at any
/// size: the tests measure each one on a phone, on its side and wide
/// (AC-E7, AC-R8).
final Map<String, PokedexState> pokedexViewStates = {
  'list': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(20),
    pageCount: 1,
    totalCount: 1351,
    openedCount: 3,
  ),
  'loading': const PokedexState(pageCount: 1),
  'next_page_loading': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(5),
    pageCount: 2,
    isLoadingPage: true,
    totalCount: 1351,
    openedCount: 3,
  ),
  'next_page_failed': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(5),
    pageCount: 2,
    pageFailure: const ServerError(),
    totalCount: 1351,
    openedCount: 3,
  ),
  'next_page_needs_connection': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(5),
    pageCount: 2,
    pageFailure: const NoConnection(),
    totalCount: 1351,
    openedCount: 3,
  ),
  'list_end': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(5),
    pageCount: 1,
    hasReachedEnd: true,
    totalCount: 5,
    openedCount: 3,
  ),
  'refreshing': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(20),
    pageCount: 1,
    isRefreshing: true,
    totalCount: 1351,
    openedCount: 3,
  ),
  'refresh_failed': PokedexState(
    status: PokedexStatus.success,
    entries: _entries(20),
    pageCount: 1,
    refreshFailure: const RequestTimeout(),
    totalCount: 1351,
    openedCount: 3,
  ),
  'list_failure': const PokedexState(
    status: PokedexStatus.failure,
    pageCount: 1,
    pageFailure: ServerError(),
  ),
  'list_empty_offline': const PokedexState(
    status: PokedexStatus.empty,
    pageCount: 1,
    pageFailure: NoConnection(),
  ),
  'list_empty_no_results': const PokedexState(
    status: PokedexStatus.empty,
    pageCount: 1,
    totalCount: 0,
  ),
};

/// The list in [state] as the previews draw it, on a screen of [size].
Widget pokedexViewScreen(
  PokedexState state, {
  Size size = const Size(390, 844),
}) => _Screen(state, size: size);

/// The first page, with three Pokémon opened.
@ThemedPreview(
  name: 'List',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listPreview() =>
    pokedexViewScreen(pokedexViewStates['list'] ?? const PokedexState());

/// The first page on its way.
@ThemedPreview(
  name: 'Loading',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listLoadingPreview() =>
    pokedexViewScreen(pokedexViewStates['loading'] ?? const PokedexState());

/// The next page on its way, at the foot.
@ThemedPreview(
  name: 'Next page loading',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget nextPageLoadingPreview() => pokedexViewScreen(
  pokedexViewStates['next_page_loading'] ?? const PokedexState(),
);

/// The next page failed: the entries stay and the foot says why.
@ThemedPreview(
  name: 'Next page failed',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget nextPageFailedPreview() => pokedexViewScreen(
  pokedexViewStates['next_page_failed'] ?? const PokedexState(),
);

/// The saved pages ended without a connection.
@ThemedPreview(
  name: 'Next page needs a connection',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget nextPageNeedsConnectionPreview() => pokedexViewScreen(
  pokedexViewStates['next_page_needs_connection'] ?? const PokedexState(),
);

/// Every page is loaded.
@ThemedPreview(
  name: 'End of the list',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listEndPreview() =>
    pokedexViewScreen(pokedexViewStates['list_end'] ?? const PokedexState());

/// A refresh on its way: the rule under the title sweeps.
@ThemedPreview(
  name: 'Refreshing',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget refreshingPreview() =>
    pokedexViewScreen(pokedexViewStates['refreshing'] ?? const PokedexState());

/// A refresh failed: the list stays and a note says why.
@ThemedPreview(
  name: 'Refresh failed',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget refreshFailedPreview() => pokedexViewScreen(
  pokedexViewStates['refresh_failed'] ?? const PokedexState(),
);

/// The first page failed with nothing saved.
@ThemedPreview(
  name: 'Failure',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listFailurePreview() => pokedexViewScreen(
  pokedexViewStates['list_failure'] ?? const PokedexState(),
);

/// The first opening, without a connection.
@ThemedPreview(
  name: 'Empty, without connection',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listEmptyOfflinePreview() => pokedexViewScreen(
  pokedexViewStates['list_empty_offline'] ?? const PokedexState(),
);

/// PokéAPI has no results.
@ThemedPreview(
  name: 'Empty, without results',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget listEmptyNoResultsPreview() => pokedexViewScreen(
  pokedexViewStates['list_empty_no_results'] ?? const PokedexState(),
);

/// A phone on its side: the list takes its compact sizes.
@ThemedPreview(
  name: 'Compact list',
  group: 'Pokédex',
  localizations: previewLocalizations,
)
Widget compactListPreview() => pokedexViewScreen(
  pokedexViewStates['list'] ?? const PokedexState(),
  size: const Size(844, 390),
);

/// The first Pokémon of the Pokédex, by name and type.
const List<(String, AppType)> _pokedex = [
  ('bulbasaur', AppType.grass),
  ('ivysaur', AppType.grass),
  ('venusaur', AppType.grass),
  ('charmander', AppType.fire),
  ('charmeleon', AppType.fire),
  ('charizard', AppType.fire),
  ('squirtle', AppType.water),
  ('wartortle', AppType.water),
  ('blastoise', AppType.water),
  ('caterpie', AppType.bug),
  ('metapod', AppType.bug),
  ('butterfree', AppType.bug),
  ('weedle', AppType.bug),
  ('kakuna', AppType.bug),
  ('beedrill', AppType.bug),
  ('pidgey', AppType.normal),
  ('pidgeotto', AppType.normal),
  ('pidgeot', AppType.normal),
  ('rattata', AppType.normal),
  ('raticate', AppType.normal),
];

/// The ones that were opened, with their types: their rows are marked.
const Map<int, List<PokemonType>> _opened = {
  1: [PokemonType.grass, PokemonType.poison],
  4: [PokemonType.fire],
  6: [PokemonType.fire, PokemonType.flying],
};

/// The first [count] entries, with the opened ones marked.
List<PokedexEntry> _entries(int count) => [
  for (final (index, (name, _)) in _pokedex.take(count).indexed)
    PokedexEntry(
      id: index + 1,
      name: name,
      spriteUrl: Uri(scheme: 'preview', path: '${index + 1}'),
      types: _opened[index + 1] ?? const [],
    ),
];

/// The list in [state], on a screen of [size].
class _Screen extends StatelessWidget {
  const new(this.state, {this.size = const Size(390, 844)});

  final PokedexState state;
  final Size size;

  @override
  Widget build(BuildContext context) => PreviewFrame(
    width: size.width,
    height: size.height,
    // The screen of the device it stands for, which is what the layout
    // reads to tell a phone.
    builder: (context, palette) => MediaQuery(
      data: MediaQuery.of(context).copyWith(size: size),
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PokemonRepository>(
            create: (_) => const _PreviewRepository(),
          ),
          RepositoryProvider<ConnectionMonitor>(
            create: (_) => const _PreviewMonitor(),
          ),
        ],
        child: BlocProvider<PokedexCubit>(
          create: (context) => _SeededPokedexCubit(
            state,
            repository: context.read(),
            connectionMonitor: context.read(),
          ),
          child: PokedexView(onEntrySelected: (entry, position) {}),
        ),
      ),
    ),
  );
}

/// The Cubit of the list, fixed in one state: what the screen asks of it
/// does nothing.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _SeededPokedexCubit extends PokedexCubit {
  new(
    PokedexState state, {
    required super.repository,
    required super.connectionMonitor,
  }) {
    emit(state);
  }

  @override
  Future<void> loadNextPage() async {}

  @override
  Future<void> retry() async {}

  @override
  Future<void> refresh() async {}
}

/// Images drawn on the spot: the repository holds none of a Pokémon
/// (G-U2).
class _PreviewRepository implements PokemonRepository {
  const new();

  @override
  Future<Uint8List> loadImage(Uri url) {
    final id = int.tryParse(url.path) ?? 1;
    return previewSpriteBytes(_pokedex[(id - 1) % _pokedex.length].$2);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewMonitor implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}
