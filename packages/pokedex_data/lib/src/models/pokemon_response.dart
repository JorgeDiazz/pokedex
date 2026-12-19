import 'package:json_annotation/json_annotation.dart';

part 'pokemon_response.g.dart';

/// The response of `GET /pokemon/{id}`, with the fields in use (AC-O9).
///
/// The whole response weighs up to 500 KB. Everything that is not declared
/// here is dropped when it is read.
@JsonSerializable()
class PokemonResponse {
  /// Creates a response of the detail endpoint.
  const new({
    required this.id,
    required this.name,
    required this.height,
    required this.weight,
    required this.types,
    required this.abilities,
    required this.stats,
    required this.sprites,
  });

  /// Reads a detail from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonResponseFromJson(json);

  /// The id of the Pokémon.
  final int id;

  /// The name, in lower case and with hyphens.
  final String name;

  /// The height in decimeters.
  final int height;

  /// The weight in hectograms.
  final int weight;

  /// The types, in the order of their slots.
  final List<PokemonTypeSlot> types;

  /// The abilities, in the order of their slots.
  final List<PokemonAbilitySlot> abilities;

  /// The base stats.
  final List<PokemonStatSlot> stats;

  /// The images of the Pokémon.
  final PokemonSprites sprites;
}

/// One type of a Pokémon.
@JsonSerializable()
class PokemonTypeSlot {
  /// Creates a type slot.
  const new({required this.type});

  /// Reads a type slot from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonTypeSlotFromJson(json);

  /// The type, by its name.
  final NamedResource type;
}

/// One ability of a Pokémon.
@JsonSerializable()
class PokemonAbilitySlot {
  /// Creates an ability slot.
  const new({required this.ability, required this.isHidden});

  /// Reads an ability slot from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonAbilitySlotFromJson(json);

  /// The ability, by its name.
  final NamedResource ability;

  /// Whether it is the hidden ability of the Pokémon.
  final bool isHidden;
}

/// One base stat of a Pokémon.
@JsonSerializable()
class PokemonStatSlot {
  /// Creates a stat slot.
  const new({required this.baseStat, required this.stat});

  /// Reads a stat slot from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonStatSlotFromJson(json);

  /// The value of the stat.
  final int baseStat;

  /// The stat, by its name.
  final NamedResource stat;
}

/// A reference of PokéAPI to another resource, of which only the name is
/// read.
@JsonSerializable()
class NamedResource {
  /// Creates a reference to a resource.
  const new({required this.name});

  /// Reads a reference from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) => _$NamedResourceFromJson(json);

  /// The name of the resource, in lower case and with hyphens.
  final String name;
}

/// The images of a Pokémon, of which only the official artwork is read.
@JsonSerializable()
class PokemonSprites {
  /// Creates the images of a Pokémon.
  const new({required this.other});

  /// Reads the images from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) => _$PokemonSpritesFromJson(json);

  /// The images that are not sprites of a game.
  final PokemonOtherSprites? other;
}

/// The images of a Pokémon that are not sprites of a game.
@JsonSerializable()
class PokemonOtherSprites {
  /// Creates the other images of a Pokémon.
  const new({required this.officialArtwork});

  /// Reads the other images from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonOtherSpritesFromJson(json);

  /// The official artwork.
  @JsonKey(name: 'official-artwork')
  final PokemonArtwork? officialArtwork;
}

/// The official artwork of a Pokémon.
@JsonSerializable()
class PokemonArtwork {
  /// Creates the official artwork of a Pokémon.
  const new({required this.frontDefault});

  /// Reads the artwork from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) => _$PokemonArtworkFromJson(json);

  /// The address of the artwork, or `null` when PokéAPI has none.
  final String? frontDefault;
}
