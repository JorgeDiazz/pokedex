import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:app_ui/previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Every preview of the detail, by name: the Widget Previewer finds them by
/// their annotation, and the tests draw each one in both themes (AC-E7).
const Map<String, Widget Function()> pokemonDetailViewPreviews = {
  'detail': detailPreview,
  'detail_radar': detailRadarPreview,
  'detail_loading': detailLoadingPreview,
  'detail_loading_direct_link': detailLoadingDirectLinkPreview,
  'detail_not_found': detailNotFoundPreview,
  'detail_offline': detailOfflinePreview,
  'detail_failure': detailFailurePreview,
  'detail_compact': detailCompactPreview,
};

/// Every state of the detail that has a preview, by name, with whether its
/// stats show as a radar, to draw it at any size: the tests measure each
/// one on a phone, on its side and wide (AC-E7, AC-R8).
final Map<String, (PokemonDetailState, {bool radar})>
pokemonDetailViewStates = {
  'detail': (
    PokemonDetailLoaded(id: 6, detail: _charizard, entry: _entry),
    radar: false,
  ),
  'detail_radar': (
    PokemonDetailLoaded(id: 6, detail: _charizard, entry: _entry),
    radar: true,
  ),
  'detail_loading': (PokemonDetailLoading(id: 6, entry: _entry), radar: false),
  'detail_loading_direct_link': (
    const PokemonDetailLoading(id: 6),
    radar: false,
  ),
  'detail_not_found': (const PokemonDetailNotFound(id: 99999), radar: false),
  'detail_offline': (PokemonDetailOffline(id: 6, entry: _entry), radar: false),
  'detail_failure': (
    PokemonDetailFailure(id: 6, failure: const ServerError(), entry: _entry),
    radar: false,
  ),
};

/// The detail in [state] as the previews draw it, on a screen of [size],
/// with its stats as a [radar] or as bars.
Widget pokemonDetailViewScreen(
  PokemonDetailState state, {
  Size size = const Size(390, 844),
  bool radar = false,
}) => _Screen(state, size: size, radar: radar);

/// The preview of the state called [name], on a screen of [size].
Widget _preview(String name, {Size size = const Size(390, 844)}) {
  final (state, :radar) =
      pokemonDetailViewStates[name] ??
      (const PokemonDetailLoading(id: 0), radar: false);
  return pokemonDetailViewScreen(state, size: size, radar: radar);
}

/// A loaded detail on a phone, with its stats as bars.
@ThemedPreview(
  name: 'Detail',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailPreview() => _preview('detail');

/// A loaded detail in the pane next to the list, with its stats as a
/// radar.
@ThemedPreview(
  name: 'Detail with the radar',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailRadarPreview() =>
    _preview('detail_radar', size: const Size(880, 800));

/// A detail on its way, opened from its row: the name and the sprite are
/// already there.
@ThemedPreview(
  name: 'Loading',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailLoadingPreview() => _preview('detail_loading');

/// A detail on its way, from a direct link: only the number is known.
@ThemedPreview(
  name: 'Loading from a link',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailLoadingDirectLinkPreview() =>
    _preview('detail_loading_direct_link');

/// A number that no Pokémon has.
@ThemedPreview(
  name: 'Not found',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailNotFoundPreview() => _preview('detail_not_found');

/// A detail that is not saved, without connection.
@ThemedPreview(
  name: 'Without connection',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailOfflinePreview() => _preview('detail_offline');

/// A detail whose request failed.
@ThemedPreview(
  name: 'Failure',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailFailurePreview() => _preview('detail_failure');

/// A phone on its side: the poster at the side and nothing scrolls.
@ThemedPreview(
  name: 'Compact detail',
  group: 'Pokémon',
  localizations: previewLocalizations,
)
Widget detailCompactPreview() => _preview('detail', size: const Size(844, 390));

final Uri _sprite = Uri(scheme: 'preview', path: 'sprite');
final Uri _artwork = Uri(scheme: 'preview', path: 'artwork');

final PokedexEntry _entry = PokedexEntry(
  id: 6,
  name: 'charizard',
  spriteUrl: _sprite,
  types: const [PokemonType.fire, PokemonType.flying],
);

final PokemonDetail _charizard = PokemonDetail(
  id: 6,
  name: 'charizard',
  spriteUrl: _sprite,
  artworkUrl: _artwork,
  types: const [PokemonType.fire, PokemonType.flying],
  heightMeters: 1.7,
  weightKilograms: 90.5,
  abilities: const [
    PokemonAbility(name: 'blaze', isHidden: false),
    PokemonAbility(name: 'solar-power', isHidden: true),
  ],
  stats: const PokemonStats(
    hp: 78,
    attack: 84,
    defense: 78,
    specialAttack: 109,
    specialDefense: 85,
    speed: 100,
  ),
);

/// The detail in [state], on a screen of [size].
class _Screen extends StatelessWidget {
  const new(this.state, {this.size = const Size(390, 844), this.radar = false});

  final PokemonDetailState state;
  final Size size;
  final bool radar;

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
        child: BlocProvider<PokemonDetailCubit>(
          create: (context) => _SeededPokemonDetailCubit(
            state,
            repository: context.read(),
            connectionMonitor: context.read(),
          ),
          child: PokemonDetailView(onBack: () {}, radar: radar),
        ),
      ),
    ),
  );
}

/// The Cubit of a detail, fixed in one state: what the screen asks of it
/// does nothing.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _SeededPokemonDetailCubit extends PokemonDetailCubit {
  new(
    PokemonDetailState state, {
    required super.repository,
    required super.connectionMonitor,
  }) : super(id: state.id, entry: state.entry) {
    emit(state);
  }

  @override
  Future<void> retry() async {}
}

/// Images drawn on the spot: the repository holds none of a Pokémon
/// (G-U2).
class _PreviewRepository implements PokemonRepository {
  const new();

  static const _artworkSide = 300;

  @override
  Future<Uint8List> loadImage(Uri url) => previewSpriteBytes(
    AppType.fire,
    side: url == _artwork ? _artworkSide : AppMetrics.regular.sprite.toInt(),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewMonitor implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}
