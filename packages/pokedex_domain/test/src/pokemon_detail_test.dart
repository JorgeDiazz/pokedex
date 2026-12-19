// The values are built without `const` on purpose: two constants are the
// same object, and that would hide a broken equality.
// ignore_for_file: prefer_const_constructors

import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

void main() {
  group(PokemonStats, () {
    PokemonStats createSubject({
      int hp = 45,
      int attack = 49,
      int defense = 49,
      int specialAttack = 65,
      int specialDefense = 65,
      int speed = 45,
    }) => PokemonStats(
      hp: hp,
      attack: attack,
      defense: defense,
      specialAttack: specialAttack,
      specialDefense: specialDefense,
      speed: speed,
    );

    test('AC-D1 two sets of stats with the same values are equal', () {
      expect(createSubject(), equals(createSubject()));
    });

    test('AC-D1 a change in any stat makes a different set', () {
      final others = [
        createSubject(hp: 1),
        createSubject(attack: 1),
        createSubject(defense: 1),
        createSubject(specialAttack: 1),
        createSubject(specialDefense: 1),
        createSubject(speed: 1),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });

    test('AC-D6 the total adds the six base stats', () {
      expect(createSubject().total, equals(318));
    });
  });

  group(PokemonDetail, () {
    final sprite = Uri.parse('https://sprites.test/pokemon/1.png');
    final artwork = Uri.parse('https://sprites.test/artwork/1.png');

    PokemonDetail createSubject({
      int id = 1,
      String name = 'bulbasaur',
      Uri? spriteUrl,
      Uri? artworkUrl,
      List<PokemonType>? types,
      double heightMeters = 0.7,
      double weightKilograms = 6.9,
      List<PokemonAbility>? abilities,
      PokemonStats? stats,
    }) => PokemonDetail(
      id: id,
      name: name,
      spriteUrl: spriteUrl ?? sprite,
      artworkUrl: artworkUrl ?? artwork,
      types: types ?? [PokemonType.grass, PokemonType.poison],
      heightMeters: heightMeters,
      weightKilograms: weightKilograms,
      abilities:
          abilities ??
          [
            PokemonAbility(name: 'overgrow', isHidden: false),
            PokemonAbility(name: 'chlorophyll', isHidden: true),
          ],
      stats:
          stats ??
          PokemonStats(
            hp: 45,
            attack: 49,
            defense: 49,
            specialAttack: 65,
            specialDefense: 65,
            speed: 45,
          ),
    );

    test('AC-D1 two details with the same values are equal', () {
      expect(createSubject(), equals(createSubject()));
    });

    test('AC-D1 a change in any field makes a different detail', () {
      final others = [
        createSubject(id: 2),
        createSubject(name: 'ivysaur'),
        createSubject(spriteUrl: Uri.parse('https://sprites.test/other.png')),
        createSubject(artworkUrl: Uri.parse('https://sprites.test/other.png')),
        createSubject(types: [PokemonType.grass]),
        createSubject(heightMeters: 1),
        createSubject(weightKilograms: 13),
        createSubject(
          abilities: [PokemonAbility(name: 'overgrow', isHidden: false)],
        ),
        createSubject(
          stats: PokemonStats(
            hp: 60,
            attack: 62,
            defense: 63,
            specialAttack: 80,
            specialDefense: 80,
            speed: 60,
          ),
        ),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });
  });
}
