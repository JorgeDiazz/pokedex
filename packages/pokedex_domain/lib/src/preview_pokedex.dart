import 'package:pokedex_domain/src/pokedex_entry.dart';
import 'package:pokedex_domain/src/pokemon_detail.dart';
import 'package:pokedex_domain/src/pokemon_type.dart';

/// A Pokémon of the previews: its number, its name and its types.
typedef PreviewPokemon = ({int id, String name, List<PokemonType> types});

/// The first twenty Pokémon of the national index, with their types.
const List<PreviewPokemon> previewPokedex = [
  (id: 1, name: 'bulbasaur', types: [PokemonType.grass, PokemonType.poison]),
  (id: 2, name: 'ivysaur', types: [PokemonType.grass, PokemonType.poison]),
  (id: 3, name: 'venusaur', types: [PokemonType.grass, PokemonType.poison]),
  (id: 4, name: 'charmander', types: [PokemonType.fire]),
  (id: 5, name: 'charmeleon', types: [PokemonType.fire]),
  (id: 6, name: 'charizard', types: [PokemonType.fire, PokemonType.flying]),
  (id: 7, name: 'squirtle', types: [PokemonType.water]),
  (id: 8, name: 'wartortle', types: [PokemonType.water]),
  (id: 9, name: 'blastoise', types: [PokemonType.water]),
  (id: 10, name: 'caterpie', types: [PokemonType.bug]),
  (id: 11, name: 'metapod', types: [PokemonType.bug]),
  (id: 12, name: 'butterfree', types: [PokemonType.bug, PokemonType.flying]),
  (id: 13, name: 'weedle', types: [PokemonType.bug, PokemonType.poison]),
  (id: 14, name: 'kakuna', types: [PokemonType.bug, PokemonType.poison]),
  (id: 15, name: 'beedrill', types: [PokemonType.bug, PokemonType.poison]),
  (id: 16, name: 'pidgey', types: [PokemonType.normal, PokemonType.flying]),
  (id: 17, name: 'pidgeotto', types: [PokemonType.normal, PokemonType.flying]),
  (id: 18, name: 'pidgeot', types: [PokemonType.normal, PokemonType.flying]),
  (id: 19, name: 'rattata', types: [PokemonType.normal]),
  (id: 20, name: 'raticate', types: [PokemonType.normal]),
];

/// Where the previews find the sprite of the Pokémon [id]. The repository
/// of each preview draws it on the spot: none of a Pokémon is kept here.
Uri previewSprite(int id) => Uri(scheme: 'preview', path: '$id');

/// Where the previews find the artwork of the Pokémon [id].
Uri previewArtwork(int id) => Uri(scheme: 'preview', path: 'artwork/$id');

/// The row of the Pokémon [id]. Only a Pokémon that was [opened] has its
/// types in its row, as in the list (AC-L15).
PokedexEntry previewEntry(int id, {bool opened = false}) {
  final (id: _, :name, :types) = previewPokedex[id - 1];
  return PokedexEntry(
    id: id,
    name: name,
    spriteUrl: previewSprite(id),
    types: opened ? types : const [],
  );
}

/// The detail of Charizard, the Pokémon that the previews open.
final PokemonDetail previewCharizard = PokemonDetail(
  id: 6,
  name: 'charizard',
  spriteUrl: previewSprite(6),
  artworkUrl: previewArtwork(6),
  types: previewPokedex[5].types,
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
