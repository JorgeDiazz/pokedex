/// The 18 types a Pokémon can have.
///
/// The name of each value is the name PokéAPI gives the type, so the data
/// layer reads one with `PokemonType.values.byName`. A name that is not here
/// makes the whole response an `UnexpectedResponse`.
///
/// The app resolves the translated label and the colors of each type from
/// the value (AC-I2, AC-U4).
enum PokemonType {
  /// The type `normal`.
  normal,

  /// The type `fire`.
  fire,

  /// The type `water`.
  water,

  /// The type `electric`.
  electric,

  /// The type `grass`.
  grass,

  /// The type `ice`.
  ice,

  /// The type `fighting`.
  fighting,

  /// The type `poison`.
  poison,

  /// The type `ground`.
  ground,

  /// The type `flying`.
  flying,

  /// The type `psychic`.
  psychic,

  /// The type `bug`.
  bug,

  /// The type `rock`.
  rock,

  /// The type `ghost`.
  ghost,

  /// The type `dragon`.
  dragon,

  /// The type `dark`.
  dark,

  /// The type `steel`.
  steel,

  /// The type `fairy`.
  fairy,
}
