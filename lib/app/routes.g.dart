// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$pokedexRoute, $pokemonRoute];

RouteBase get $pokedexRoute => GoRouteData.$route(
  path: '/',
  hasOverriddenOnExit: false,
  factory: $PokedexRoute._fromState,
);

mixin $PokedexRoute on GoRouteData {
  static PokedexRoute _fromState(GoRouterState state) => const PokedexRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $pokemonRoute => GoRouteData.$route(
  path: '/pokemon/:id',
  hasOverriddenOnExit: false,
  factory: $PokemonRoute._fromState,
);

mixin $PokemonRoute on GoRouteData {
  static PokemonRoute _fromState(GoRouterState state) =>
      PokemonRoute(id: int.parse(state.pathParameters['id']!));

  PokemonRoute get _self => this as PokemonRoute;

  @override
  String get location => GoRouteData.$location(
    '/pokemon/${Uri.encodeComponent(_self.id.toString())}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
