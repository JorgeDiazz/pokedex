import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

/// The real detail of Bulbasaur, whose second ability is hidden.
Map<String, dynamic> _bulbasaur() =>
    jsonDecode(File('test/fixtures/pokemon_1.json').readAsStringSync())
        as Map<String, dynamic>;

PokemonDetail _detail(List<PokemonAbility> abilities) => PokemonDetail(
  id: 25,
  name: 'pikachu',
  spriteUrl: spriteUrlOf(25),
  artworkUrl: null,
  types: const [PokemonType.electric],
  heightMeters: 0.4,
  weightKilograms: 6,
  abilities: abilities,
  stats: const PokemonStats(
    hp: 35,
    attack: 55,
    defense: 40,
    specialAttack: 50,
    specialDefense: 50,
    speed: 90,
  ),
);

/// The two data that the approved design shows and the first contract did
/// not carry, from the response of PokéAPI to what the database gives back.
void main() {
  group(PokemonResponse, () {
    test('AC-D8 reads whether each ability of a real detail is hidden', () {
      final pokemon = PokemonResponse.fromJson(_bulbasaur());

      expect([
        for (final slot in pokemon.abilities) slot.isHidden,
      ], equals([false, true]));
    });

    test('AC-D8 rejects an ability that does not say whether it is '
        'hidden', () {
      final json = _bulbasaur();
      ((json['abilities'] as List).first as Map).remove('is_hidden');

      expect(
        () => PokemonResponse.fromJson(json),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });

  group('PokemonResponseMapper', () {
    test('AC-D8 marks hidden every ability that PokéAPI marks with '
        'is_hidden, and no other', () {
      final json = _bulbasaur();
      final [overgrow, chlorophyll] = json['abilities'] as List;
      (overgrow as Map)['is_hidden'] = true;
      (chlorophyll as Map)['is_hidden'] = false;

      expect(
        PokemonResponse.fromJson(json).toDetail().abilities,
        equals(const [
          PokemonAbility(name: 'overgrow', isHidden: true),
          PokemonAbility(name: 'chlorophyll', isHidden: false),
        ]),
      );
    });
  });

  group(PokedexDatabase, () {
    late PokedexDatabase database;

    setUp(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      database = PokedexDatabase(NativeDatabase.memory());
      addTearDown(database.close);
    });

    test('AC-D8 keeps which abilities are hidden, in the order of '
        'PokéAPI', () async {
      final detail = _detail(const [
        PokemonAbility(name: 'lightning-rod', isHidden: true),
        PokemonAbility(name: 'static', isHidden: false),
        PokemonAbility(name: 'surge-surfer', isHidden: true),
      ]);

      await database.saveDetail(detail, savedAt: DateTime(2026, 12, 19));

      expect(await database.watchDetail(25).first, equals(detail));
    });

    test('AC-L15 marks an opened entry with both types of its detail, in '
        'their order', () async {
      final entry = PokedexEntry(
        id: 6,
        name: 'charizard',
        spriteUrl: spriteUrlOf(6),
        types: const [],
      );
      await database.savePage(
        page: 0,
        entries: [entry],
        hasNextPage: false,
        totalCount: 1,
        savedAt: DateTime(2026, 12, 19),
      );

      await database.saveDetail(
        PokemonDetail(
          id: 6,
          name: 'charizard',
          spriteUrl: spriteUrlOf(6),
          artworkUrl: null,
          types: const [PokemonType.fire, PokemonType.flying],
          heightMeters: 1.7,
          weightKilograms: 90.5,
          abilities: const [PokemonAbility(name: 'blaze', isHidden: false)],
          stats: const PokemonStats(
            hp: 78,
            attack: 84,
            defense: 78,
            specialAttack: 109,
            specialDefense: 85,
            speed: 100,
          ),
        ),
        savedAt: DateTime(2026, 12, 19),
      );

      expect(
        (await database.watchListing().first).entries.single.types,
        equals(const [PokemonType.fire, PokemonType.flying]),
      );
    });
  });
}
