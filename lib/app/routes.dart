import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/view/pokedex_page.dart';

part 'routes.g.dart';

/// The key of the page that both routes build.
///
/// Because the key is the same, going from one route to the other updates
/// the page in place instead of replacing it, so its state survives. That is
/// what makes the two panes possible (decision 0006).
const pokedexPageKey = ValueKey<String>('pokedex');

/// The Pokédex with no Pokémon selected.
@TypedGoRoute<PokedexRoute>(path: '/')
class PokedexRoute extends GoRouteData with $PokedexRoute {
  /// Creates the route of the Pokédex with no selection.
  const new();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      const NoTransitionPage<void>(key: pokedexPageKey, child: PokedexPage());
}

/// The Pokédex with the Pokémon [id] selected.
@TypedGoRoute<PokemonRoute>(path: '/pokemon/:id')
class PokemonRoute extends GoRouteData with $PokemonRoute {
  /// Creates the route of the Pokédex with the Pokémon [id] selected.
  const new({required this.id});

  /// The id of the selected Pokémon.
  final int id;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      NoTransitionPage<void>(
        key: pokedexPageKey,
        child: PokedexPage(selectedId: id),
      );
}
