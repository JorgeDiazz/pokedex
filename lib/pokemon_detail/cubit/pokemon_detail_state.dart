part of 'pokemon_detail_cubit.dart';

/// What the screen of a detail shows, in one of five cases that exclude
/// each other (decision 0005).
///
/// Every case carries what shows from the first instant, also while the
/// detail is not there (AC-D7): the [id], always, and the [entry] when the
/// Pokémon was already known.
sealed class PokemonDetailState extends Equatable {
  const new({required this.id, this.entry});

  /// The id of the Pokémon, which is the number that the screen shows.
  final int id;

  /// The row of the listing that the detail was opened from, with the name
  /// and the sprite to show while the detail arrives, or `null` when the
  /// screen was opened from its URL.
  final PokedexEntry? entry;

  @override
  List<Object?> get props => [id, entry];
}

/// The detail is on its way (AC-D2).
final class PokemonDetailLoading extends PokemonDetailState {
  /// Creates the state of a detail that is on its way.
  const new({required super.id, super.entry});
}

/// The detail is saved, fresh or stale, and the screen shows it (AC-D1).
final class PokemonDetailLoaded extends PokemonDetailState {
  /// Creates the state that shows [detail].
  const new({required super.id, required this.detail, super.entry});

  /// The detail as the local database holds it.
  final PokemonDetail detail;

  @override
  List<Object?> get props => [...super.props, detail];
}

/// No Pokémon has this id: the screen links back to the listing (AC-D3).
final class PokemonDetailNotFound extends PokemonDetailState {
  /// Creates the state of a Pokémon that does not exist.
  const new({required super.id, super.entry});
}

/// The detail is not saved and asking for it needs a connection (AC-O3).
final class PokemonDetailOffline extends PokemonDetailState {
  /// Creates the state of a detail that needs a connection.
  const new({required super.id, super.entry});
}

/// The detail is not saved and its request failed for another reason
/// (AC-D2).
final class PokemonDetailFailure extends PokemonDetailState {
  /// Creates the state of a detail whose request failed with [failure].
  const new({required super.id, required this.failure, super.entry});

  /// Why the request failed: a [RequestTimeout], a [ServerError] or an
  /// [UnexpectedResponse]. The other two cases have their own state.
  final PokedexFailure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
