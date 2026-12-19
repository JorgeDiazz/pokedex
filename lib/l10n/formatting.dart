import 'package:intl/intl.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// How the screens write what PokéAPI gives: names, numbers, measures,
/// types, stats and the reasons of a failure.
///
/// It lives with the translations because every feature needs it and the
/// features do not import each other (G-A7).
extension PokedexFormatting on AppLocalizations {
  /// A name as PokéAPI gives it, made readable: `mr-mime` is "Mr Mime"
  /// (AC-L2, AC-I2).
  String readableName(String name) => name
      .split('-')
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');

  /// The digits of the number of the Pokémon [id], four at least: `0025`.
  /// A negative one, which only an address can ask for, shows as it was
  /// asked: `-1`.
  String digits(int id) => id < 0 ? '$id' : '$id'.padLeft(4, '0');

  /// The number of the Pokémon [id] as it is shown: `#0025` (AC-L2).
  String number(int id) => pokemonNumber(digits(id));

  /// A height or a weight with one decimal, in the way of the language:
  /// `1,7` in Spanish and `1.7` in English.
  String measure(double value) => NumberFormat('0.0', localeName).format(value);

  /// Why a request failed, in a sentence (AC-N2).
  String reason(PokedexFailure failure) => switch (failure) {
    NoConnection() => failureNoConnection,
    RequestTimeout() => failureTimeout,
    NotFound() => failureNotFound,
    ServerError() => failureServer,
    UnexpectedResponse() => failureUnexpected,
  };

  /// The translated name of [type] (AC-I2).
  String typeName(PokemonType type) => switch (type) {
    PokemonType.normal => typeNormal,
    PokemonType.fire => typeFire,
    PokemonType.water => typeWater,
    PokemonType.electric => typeElectric,
    PokemonType.grass => typeGrass,
    PokemonType.ice => typeIce,
    PokemonType.fighting => typeFighting,
    PokemonType.poison => typePoison,
    PokemonType.ground => typeGround,
    PokemonType.flying => typeFlying,
    PokemonType.psychic => typePsychic,
    PokemonType.bug => typeBug,
    PokemonType.rock => typeRock,
    PokemonType.ghost => typeGhost,
    PokemonType.dragon => typeDragon,
    PokemonType.dark => typeDark,
    PokemonType.steel => typeSteel,
    PokemonType.fairy => typeFairy,
  };

  /// The six base stats with their translated names, in the order of
  /// PokéAPI (AC-I2).
  List<(String, int)> namedStats(PokemonStats stats) => [
    (statHp, stats.hp),
    (statAttack, stats.attack),
    (statDefense, stats.defense),
    (statSpecialAttack, stats.specialAttack),
    (statSpecialDefense, stats.specialDefense),
    (statSpeed, stats.speed),
  ];
}
