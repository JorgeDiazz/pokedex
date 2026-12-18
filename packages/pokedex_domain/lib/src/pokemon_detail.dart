import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/src/pokemon_type.dart';

/// What the detail screen shows of a Pokémon (AC-D1).
///
/// It holds only the fields the app uses of the detail endpoint, which is
/// also all that gets saved (AC-O9).
final class PokemonDetail extends Equatable {
  /// Creates the detail of the Pokémon with the given [id].
  const new({
    required this.id,
    required this.name,
    required this.spriteUrl,
    required this.artworkUrl,
    required this.types,
    required this.heightMeters,
    required this.weightKilograms,
    required this.abilities,
    required this.stats,
  });

  /// The id that PokéAPI gives the Pokémon.
  final int id;

  /// The name as PokéAPI gives it, in lower case and with hyphens, like
  /// `mr-mime`. Making it readable is up to the app (AC-I2).
  final String name;

  /// Where the small image of the Pokémon is, the same address as the
  /// `PokedexEntry.spriteUrl` of its row.
  ///
  /// The data layer builds it from the [id]. With it, a detail that is
  /// saved shows its sprite from the first instant, also when it was not
  /// opened from its row (AC-D7).
  final Uri spriteUrl;

  /// Where the official artwork is, to ask the repository for its bytes
  /// with `PokemonRepository.loadImage`, or `null` when PokéAPI has no
  /// artwork for this Pokémon.
  ///
  /// It is the address that the detail response brings.
  final Uri? artworkUrl;

  /// The types of the Pokémon, one or two, in the order of PokéAPI.
  ///
  /// It is never empty: a detail response without types is an
  /// `UnexpectedResponse` and is not saved. The first type is the
  /// `PokedexEntry.primaryType` of its row, so a row without it is always a
  /// row that was not opened (AC-L15).
  final List<PokemonType> types;

  /// The height in meters. PokéAPI gives decimeters: the data layer divides
  /// by 10.
  final double heightMeters;

  /// The weight in kilograms. PokéAPI gives hectograms: the data layer
  /// divides by 10.
  final double weightKilograms;

  /// The names of the abilities as PokéAPI gives them, like `lightning-rod`,
  /// in the order of PokéAPI. Making them readable is up to the app (AC-I2).
  final List<String> abilities;

  /// The six base stats.
  final PokemonStats stats;

  @override
  List<Object?> get props => [
    id,
    name,
    spriteUrl,
    artworkUrl,
    types,
    heightMeters,
    weightKilograms,
    abilities,
    stats,
  ];
}

/// The six base stats of a Pokémon.
final class PokemonStats extends Equatable {
  /// Creates the base stats of a Pokémon.
  const new({
    required this.hp,
    required this.attack,
    required this.defense,
    required this.specialAttack,
    required this.specialDefense,
    required this.speed,
  });

  /// The stat that PokéAPI calls `hp`.
  final int hp;

  /// The stat that PokéAPI calls `attack`.
  final int attack;

  /// The stat that PokéAPI calls `defense`.
  final int defense;

  /// The stat that PokéAPI calls `special-attack`.
  final int specialAttack;

  /// The stat that PokéAPI calls `special-defense`.
  final int specialDefense;

  /// The stat that PokéAPI calls `speed`.
  final int speed;

  /// The sum of the six stats (AC-D6).
  int get total =>
      hp + attack + defense + specialAttack + specialDefense + speed;

  @override
  List<Object?> get props => [
    hp,
    attack,
    defense,
    specialAttack,
    specialDefense,
    speed,
  ];
}
