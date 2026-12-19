import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:app_ui/previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:pokedex_domain/previews.dart';

/// Every preview of the page, by name: the Widget Previewer finds them by
/// their annotation, and the tests draw each one in both themes (AC-E7).
const Map<String, Widget Function()> pokedexPagePreviews = {
  'cover': coverPagePreview,
  'two_panes': twoPanesPreview,
  'one_column': oneColumnPreview,
  'one_column_detail': oneColumnDetailPreview,
};

/// The page with the Pokémon [selectedId] selected, if any, as the previews
/// draw it, on a screen of [size].
Widget pokedexPageScreen({int? selectedId, Size size = const Size(390, 844)}) =>
    _Screen(selectedId: selectedId, size: size);

/// A wide window with nothing selected: the cover at the right.
@ThemedPreview(
  name: 'Cover',
  group: 'Navigation',
  localizations: previewLocalizations,
)
Widget coverPagePreview() => pokedexPageScreen(size: const Size(1280, 800));

/// A wide window with Charizard selected: the list and its detail.
@ThemedPreview(
  name: 'Two panes',
  group: 'Navigation',
  localizations: previewLocalizations,
)
Widget twoPanesPreview() =>
    pokedexPageScreen(selectedId: 6, size: const Size(1280, 800));

/// A phone with nothing selected: the list takes the screen.
@ThemedPreview(
  name: 'One column',
  group: 'Navigation',
  localizations: previewLocalizations,
)
Widget oneColumnPreview() => pokedexPageScreen();

/// A phone with Charizard selected: its detail over the list.
@ThemedPreview(
  name: 'One column, detail',
  group: 'Navigation',
  localizations: previewLocalizations,
)
Widget oneColumnDetailPreview() => pokedexPageScreen(selectedId: 6);

/// The first twelve rows, with Charizard opened: the previews open it.
final List<PokedexEntry> _entries = [
  for (var id = 1; id <= 12; id++)
    previewEntry(id, opened: id == previewCharizard.id),
];

/// The page on a screen of [size].
class _Screen extends StatelessWidget {
  const new({required this.selectedId, required this.size});

  final int? selectedId;
  final Size size;

  @override
  Widget build(BuildContext context) => PreviewFrame(
    width: size.width,
    height: size.height,
    // The screen of the device it stands for, which is what the layout
    // reads to choose one pane or two.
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
            repository: context.read(),
            connectionMonitor: context.read(),
          ),
          child: PokedexPage(selectedId: selectedId),
        ),
      ),
    ),
  );
}

/// The Cubit of the list, with its first page shown: what the screen asks
/// of it does nothing.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _SeededPokedexCubit extends PokedexCubit {
  new({required super.repository, required super.connectionMonitor}) {
    emit(
      PokedexState(
        status: PokedexStatus.success,
        entries: _entries,
        pageCount: 1,
        hasReachedEnd: true,
        totalCount: 1351,
        openedCount: 1,
      ),
    );
  }

  @override
  Future<void> loadNextPage() async {}

  @override
  Future<void> retry() async {}

  @override
  Future<void> refresh() async {}
}

/// A detail for every Pokémon, and images drawn on the spot: the
/// repository holds none of a Pokémon (G-U2).
class _PreviewRepository implements PokemonRepository {
  const new();

  static const _artworkSide = 300;

  /// Only Charizard is saved: it is the one the previews open.
  @override
  Stream<PokemonDetail?> watchPokemon(int id) =>
      Stream.value(id == previewCharizard.id ? previewCharizard : null);

  @override
  Future<void> ensurePokemon(
    int id, {
    CancellationSignal? cancellation,
  }) async {}

  @override
  Future<Uint8List> loadImage(Uri url) {
    final id = int.tryParse(url.pathSegments.last) ?? 1;
    final (id: _, name: _, :types) = previewPokedex[id - 1];
    final type = AppType.values.byName(types.first.name);
    return url == previewArtwork(id)
        ? previewSpriteBytes(type, side: _artworkSide)
        : previewSpriteBytes(type);
  }

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewMonitor implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}
