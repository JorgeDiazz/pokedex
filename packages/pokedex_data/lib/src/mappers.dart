import 'package:pokedex_data/src/models/pokemon_page_response.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Where the small images live: one `{id}.png` per Pokémon (decision 0002).
final Uri _spritesUrl = Uri.parse(
  'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/',
);

final _trailingId = RegExp(r'/(\d+)/?$');

final Map<String, PokemonType> _typesByName = PokemonType.values.asNameMap();

/// The address of the small image of the Pokémon [id], which no request is
/// needed to know (AC-L4).
Uri spriteUrlOf(int id) => _spritesUrl.resolve('$id.png');

/// The id that ends [resourceUrl], like the 25 of `.../pokemon/25/` (AC-L3).
///
/// Throws an [UnexpectedResponse] when the address does not end with an id.
int pokemonIdOf(String resourceUrl) =>
    int.tryParse(_trailingId.firstMatch(resourceUrl)?.group(1) ?? '') ??
    (throw const UnexpectedResponse());

/// Reads the entries of a page of the list endpoint.
extension PokemonPageMapper on PokemonPageResponse {
  /// The entries of the page, in the order of PokéAPI.
  ///
  /// None has types yet: that mark comes from the saved details, when the
  /// database reads the listing.
  ///
  /// Throws an [UnexpectedResponse] when a result has no id in its address.
  List<PokedexEntry> toEntries() => results.map((result) {
    final id = pokemonIdOf(result.url);
    return PokedexEntry(
      id: id,
      name: result.name,
      spriteUrl: spriteUrlOf(id),
      types: const [],
    );
  }).toList();
}

/// Reads the detail of a response of the detail endpoint.
extension PokemonResponseMapper on PokemonResponse {
  /// The detail, with its measures in meters and kilograms.
  ///
  /// Throws an [UnexpectedResponse] when the response has no types, more
  /// types than a [PokemonDetail] holds, a type that [PokemonType] does not
  /// have or fewer than the six stats.
  PokemonDetail toDetail() {
    final types = [
      for (final slot in this.types)
        _typesByName[slot.type.name] ?? (throw const UnexpectedResponse()),
    ];
    if (types.isEmpty || types.length > 2) throw const UnexpectedResponse();
    final stats = {
      for (final slot in this.stats) slot.stat.name: slot.baseStat,
    };
    int stat(String name) => stats[name] ?? (throw const UnexpectedResponse());
    final artwork = sprites.other?.officialArtwork?.frontDefault;
    return PokemonDetail(
      id: id,
      name: name,
      spriteUrl: spriteUrlOf(id),
      artworkUrl: artwork == null ? null : Uri.tryParse(artwork),
      types: types,
      heightMeters: height / 10,
      weightKilograms: weight / 10,
      abilities: [
        for (final slot in abilities)
          PokemonAbility(name: slot.ability.name, isHidden: slot.isHidden),
      ],
      stats: PokemonStats(
        hp: stat('hp'),
        attack: stat('attack'),
        defense: stat('defense'),
        specialAttack: stat('special-attack'),
        specialDefense: stat('special-defense'),
        speed: stat('speed'),
      ),
    );
  }
}
