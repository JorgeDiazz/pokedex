import 'dart:convert';
import 'dart:io';

import 'package:json_annotation/json_annotation.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:test/test.dart';

Map<String, dynamic> _bulbasaur() =>
    jsonDecode(File('test/fixtures/pokemon_1.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  group(PokemonResponse, () {
    group('fromJson', () {
      test('reads the fields the app uses of a real detail', () {
        final pokemon = PokemonResponse.fromJson(_bulbasaur());

        expect(pokemon.id, equals(1));
        expect(pokemon.name, equals('bulbasaur'));
        expect(pokemon.height, equals(7));
        expect(pokemon.weight, equals(69));
        expect(
          pokemon.types.map((slot) => slot.type.name),
          equals(['grass', 'poison']),
        );
        expect(
          pokemon.abilities.map((slot) => slot.ability.name),
          equals(['overgrow', 'chlorophyll']),
        );
        expect(
          {for (final slot in pokemon.stats) slot.stat.name: slot.baseStat},
          equals({
            'hp': 45,
            'attack': 49,
            'defense': 49,
            'special-attack': 65,
            'special-defense': 65,
            'speed': 45,
          }),
        );
        expect(
          pokemon.sprites.other?.officialArtwork?.frontDefault,
          equals(
            'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
            'sprites/pokemon/other/official-artwork/1.png',
          ),
        );
      });

      test('reads a detail whose official artwork is null', () {
        final json = _bulbasaur();
        ((json['sprites'] as Map)['other'] as Map)['official-artwork'] = {
          'front_default': null,
        };

        final pokemon = PokemonResponse.fromJson(json);

        expect(pokemon.sprites.other?.officialArtwork?.frontDefault, isNull);
      });

      test('reads a detail without other sprites', () {
        final json = _bulbasaur()..['sprites'] = <String, dynamic>{};

        final pokemon = PokemonResponse.fromJson(json);

        expect(pokemon.sprites.other, isNull);
      });

      test('rejects a detail without stats', () {
        final json = _bulbasaur()..remove('stats');

        expect(
          () => PokemonResponse.fromJson(json),
          throwsA(isA<CheckedFromJsonException>()),
        );
      });

      test('rejects a detail whose height has another type', () {
        final json = _bulbasaur()..['height'] = '7';

        expect(
          () => PokemonResponse.fromJson(json),
          throwsA(isA<CheckedFromJsonException>()),
        );
      });
    });
  });
}
