import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:pokedex_domain/previews.dart';
import 'package:test/test.dart';

/// The Pokémon that every preview shows, and so every golden test: one set
/// of data for each, wherever it appears.
void main() {
  group('previewPokedex', () {
    test('AC-E7 holds the first twenty Pokémon of the national index, in '
        'order', () {
      expect([
        for (final pokemon in previewPokedex) pokemon.id,
      ], equals([for (var id = 1; id <= 20; id++) id]));
    });

    test('AC-E7 gives Charizard its two types', () {
      final (:id, :name, :types) = previewPokedex[5];

      expect((id, name), equals((6, 'charizard')));
      expect(types, equals([PokemonType.fire, PokemonType.flying]));
    });
  });

  group('previewEntry', () {
    test('AC-E7 keeps the types of a Pokémon that was not opened out of its '
        'row', () {
      expect(
        previewEntry(4),
        equals(
          PokedexEntry(
            id: 4,
            name: 'charmander',
            spriteUrl: previewSprite(4),
            types: const [],
          ),
        ),
      );
    });

    test('AC-E7 marks the row of an opened Pokémon with its types', () {
      expect(
        previewEntry(6, opened: true).types,
        equals([PokemonType.fire, PokemonType.flying]),
      );
    });
  });

  group('previewCharizard', () {
    test('AC-E7 is the detail of the Charizard of the list, with its hidden '
        'ability', () {
      expect(
        (
          previewCharizard.id,
          previewCharizard.name,
          previewCharizard.types,
          previewCharizard.spriteUrl,
          previewCharizard.artworkUrl,
          previewCharizard.abilities.last,
        ),
        equals((
          6,
          'charizard',
          previewPokedex[5].types,
          previewSprite(6),
          previewArtwork(6),
          const PokemonAbility(name: 'solar-power', isHidden: true),
        )),
      );
    });
  });

  group('previewArtwork', () {
    test('AC-E7 tells the artwork of a Pokémon from its sprite', () {
      expect(previewArtwork(6), isNot(equals(previewSprite(6))));
    });
  });
}
