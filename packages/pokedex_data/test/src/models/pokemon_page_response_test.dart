import 'dart:convert';
import 'dart:io';

import 'package:json_annotation/json_annotation.dart';
import 'package:pokedex_data/src/models/pokemon_page_response.dart';
import 'package:test/test.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  group(PokemonPageResponse, () {
    group('fromJson', () {
      test('reads the total, the next page and the results of a page', () {
        final page = PokemonPageResponse.fromJson(_fixture('page_0.json'));

        expect(page.count, equals(1351));
        expect(
          page.next,
          equals('https://pokeapi.co/api/v2/pokemon?offset=20&limit=20'),
        );
        expect(page.results, hasLength(20));
        expect(page.results.first.name, equals('bulbasaur'));
        expect(
          page.results.first.url,
          equals('https://pokeapi.co/api/v2/pokemon/1/'),
        );
      });

      test('reads a last page, which has no next page', () {
        final page = PokemonPageResponse.fromJson(_fixture('page_1340.json'));

        expect(page.next, isNull);
        expect(page.results, hasLength(11));
      });

      test('reads a page past the end of the list, which has no results', () {
        final page = PokemonPageResponse.fromJson(_fixture('page_2000.json'));

        expect(page.next, isNull);
        expect(page.results, isEmpty);
      });

      test('rejects a page without the field of the next page', () {
        final json = _fixture('page_0.json')..remove('next');

        expect(
          () => PokemonPageResponse.fromJson(json),
          throwsA(isA<CheckedFromJsonException>()),
        );
      });

      test('rejects a result whose name has another type', () {
        final json = _fixture('page_0.json');
        (json['results'] as List).first = {'name': 1, 'url': 'x'};

        expect(
          () => PokemonPageResponse.fromJson(json),
          throwsA(isA<CheckedFromJsonException>()),
        );
      });
    });
  });
}
