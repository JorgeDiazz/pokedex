import 'dart:convert';
import 'dart:io';

import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/models/pokemon_page_response.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

PokemonResponse _bulbasaur([void Function(Map<String, dynamic> json)? change]) {
  final json = _fixture('pokemon_1.json');
  change?.call(json);
  return PokemonResponse.fromJson(json);
}

void main() {
  group('pokemonIdOf', () {
    test('G-D1 reads the id 25 from the URL of the resource', () {
      expect(pokemonIdOf('https://pokeapi.co/api/v2/pokemon/25/'), equals(25));
    });

    test('G-D1 reads the id 10001 from the URL of the resource', () {
      expect(
        pokemonIdOf('https://pokeapi.co/api/v2/pokemon/10001/'),
        equals(10001),
      );
    });

    test('reads the id of a URL without the last slash', () {
      expect(pokemonIdOf('https://pokeapi.co/api/v2/pokemon/7'), equals(7));
    });

    test('AC-N2 makes a resource URL without an id an $UnexpectedResponse', () {
      expect(
        () => pokemonIdOf('https://pokeapi.co/api/v2/pokemon/pikachu/'),
        throwsA(const UnexpectedResponse()),
      );
    });
  });

  group('spriteUrlOf', () {
    test('AC-L4 builds the address of the sprite from the id', () {
      expect(
        spriteUrlOf(10001),
        equals(
          Uri.parse(
            'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
            'sprites/pokemon/10001.png',
          ),
        ),
      );
    });
  });

  group('PokemonPageMapper', () {
    group('toEntries', () {
      test('AC-L3 gives deoxys-attack the id 10001 of its URL, which is not '
          'the one its position would give', () {
        final page = PokemonPageResponse.fromJson(_fixture('page_1020.json'));

        final entries = page.toEntries();

        expect(
          entries[5],
          equals(
            PokedexEntry(
              id: 10001,
              name: 'deoxys-attack',
              spriteUrl: spriteUrlOf(10001),
              types: const [],
            ),
          ),
        );
      });

      test('keeps the entries in the order of PokéAPI', () {
        final page = PokemonPageResponse.fromJson(_fixture('page_0.json'));

        final entries = page.toEntries();

        expect(
          entries.map((entry) => entry.id),
          equals(Iterable.generate(20, (index) => index + 1)),
        );
        expect(entries.first.name, equals('bulbasaur'));
      });
    });
  });

  group('PokemonResponseMapper', () {
    group('toDetail', () {
      test('maps the fields that a real detail brings', () {
        expect(
          _bulbasaur().toDetail(),
          equals(
            PokemonDetail(
              id: 1,
              name: 'bulbasaur',
              spriteUrl: spriteUrlOf(1),
              artworkUrl: Uri.parse(
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
                'sprites/pokemon/other/official-artwork/1.png',
              ),
              types: const [PokemonType.grass, PokemonType.poison],
              heightMeters: 0.7,
              weightKilograms: 6.9,
              abilities: const [
                PokemonAbility(name: 'overgrow', isHidden: false),
                PokemonAbility(name: 'chlorophyll', isHidden: false),
              ],
              stats: const PokemonStats(
                hp: 45,
                attack: 49,
                defense: 49,
                specialAttack: 65,
                specialDefense: 65,
                speed: 45,
              ),
            ),
          ),
        );
      });

      test('leaves the artwork empty when PokéAPI has none', () {
        final response = _bulbasaur(
          (json) => (json['sprites'] as Map).remove('other'),
        );

        expect(response.toDetail().artworkUrl, isNull);
      });

      test('AC-N2 makes a detail without types an $UnexpectedResponse', () {
        final response = _bulbasaur((json) => json['types'] = <Object>[]);

        expect(response.toDetail, throwsA(const UnexpectedResponse()));
      });

      test('AC-N2 makes a detail with more types than a $PokemonDetail '
          'holds an $UnexpectedResponse', () {
        final response = _bulbasaur((json) {
          final types = json['types'] as List;
          types.add(types.first);
        });

        expect(response.toDetail, throwsA(const UnexpectedResponse()));
      });

      test('AC-N2 makes a type name that $PokemonType does not have an '
          '$UnexpectedResponse', () {
        final response = _bulbasaur(
          (json) =>
              (((json['types'] as List).first as Map)['type'] as Map)['name'] =
                  'stellar',
        );

        expect(response.toDetail, throwsA(const UnexpectedResponse()));
      });

      test('AC-N2 makes a detail that lacks one of the six stats an '
          '$UnexpectedResponse', () {
        final response = _bulbasaur(
          (json) => (json['stats'] as List).removeLast(),
        );

        expect(response.toDetail, throwsA(const UnexpectedResponse()));
      });
    });
  });
}
