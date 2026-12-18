import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/src/pokemon_type.dart';

/// A Pokémon as the listing shows it: one row of the Pokédex.
///
/// It holds only what a page of the list endpoint gives, plus the mark of
/// the rows that were opened. Reading it never needs the detail endpoint
/// (AC-L4).
final class PokedexEntry extends Equatable {
  /// Creates the entry of the Pokémon with the given [id].
  const new({
    required this.id,
    required this.name,
    required this.spriteUrl,
    required this.primaryType,
  });

  /// The id that PokéAPI gives the Pokémon, taken from the URL of its
  /// resource and never from its position in the list (AC-L3).
  ///
  /// The ids are not consecutive: they go from 1 to 1025 and from 10001 on.
  final int id;

  /// The name as PokéAPI gives it, in lower case and with hyphens, like
  /// `mr-mime`. Making it readable is up to the app (AC-L2).
  final String name;

  /// Where the small image of the Pokémon is, to ask the repository for its
  /// bytes with `PokemonRepository.loadImage`.
  ///
  /// The data layer builds it from the [id], without any request (AC-L4).
  /// Nothing guarantees that an image exists there.
  final Uri spriteUrl;

  /// The first type of the Pokémon when its detail is saved, and `null`
  /// when it is not.
  ///
  /// It is the mark of an opened row: its color, and the proof that the
  /// detail can be shown without connection (AC-L15). It comes from the
  /// local database, so a row gets it as soon as its detail is saved and
  /// keeps it when the saved detail goes stale. A saved detail always has a
  /// type, so `null` only ever means that the row was not opened.
  final PokemonType? primaryType;

  @override
  List<Object?> get props => [id, name, spriteUrl, primaryType];
}
