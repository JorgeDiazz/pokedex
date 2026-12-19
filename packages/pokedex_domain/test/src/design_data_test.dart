// The values are built without `const` on purpose: two constants are the
// same object, and that would hide a broken equality.
// ignore_for_file: prefer_const_constructors

import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

/// The two data that the approved design shows and the first contract did
/// not carry: both types of an opened row and the hidden ability.
void main() {
  group(PokedexEntry, () {
    PokedexEntry createSubject({List<PokemonType> types = const []}) =>
        PokedexEntry(
          id: 6,
          name: 'charizard',
          spriteUrl: Uri.parse('https://sprites.test/pokemon/6.png'),
          types: types,
        );

    test('AC-L15 two opened entries with the same types are equal', () {
      expect(
        createSubject(types: [PokemonType.fire, PokemonType.flying]),
        equals(createSubject(types: [PokemonType.fire, PokemonType.flying])),
      );
    });

    test('AC-L15 no types, one type, another second type or another order '
        'make a different entry', () {
      final others = [
        createSubject(),
        createSubject(types: [PokemonType.fire]),
        createSubject(types: [PokemonType.fire, PokemonType.dragon]),
        createSubject(types: [PokemonType.flying, PokemonType.fire]),
      ];

      expect(
        others,
        everyElement(
          isNot(
            equals(
              createSubject(types: [PokemonType.fire, PokemonType.flying]),
            ),
          ),
        ),
      );
    });
  });

  group(PokemonAbility, () {
    test('AC-D8 two abilities with the same name and the same mark are '
        'equal', () {
      expect(
        PokemonAbility(name: 'solar-power', isHidden: true),
        equals(PokemonAbility(name: 'solar-power', isHidden: true)),
      );
    });

    test('AC-D8 the mark of a hidden ability or another name make a '
        'different ability', () {
      final others = [
        PokemonAbility(name: 'solar-power', isHidden: false),
        PokemonAbility(name: 'blaze', isHidden: true),
      ];

      expect(
        others,
        everyElement(
          isNot(equals(PokemonAbility(name: 'solar-power', isHidden: true))),
        ),
      );
    });
  });

  group(PokemonDetail, () {
    PokemonDetail createSubject({required bool hidden}) => PokemonDetail(
      id: 6,
      name: 'charizard',
      spriteUrl: Uri.parse('https://sprites.test/pokemon/6.png'),
      artworkUrl: null,
      types: const [PokemonType.fire, PokemonType.flying],
      heightMeters: 1.7,
      weightKilograms: 90.5,
      abilities: [
        PokemonAbility(name: 'blaze', isHidden: false),
        PokemonAbility(name: 'solar-power', isHidden: hidden),
      ],
      stats: PokemonStats(
        hp: 78,
        attack: 84,
        defense: 78,
        specialAttack: 109,
        specialDefense: 85,
        speed: 100,
      ),
    );

    test('AC-D8 which ability is hidden makes a different detail', () {
      expect(
        createSubject(hidden: true),
        isNot(equals(createSubject(hidden: false))),
      );
    });
  });
}
