// The tests compare instances that must not be the same constant.
// ignore_for_file: prefer_const_constructors

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The name of the case of [state], from a switch that the compiler checks
/// for the five cases.
String _caseOf(PokemonDetailState state) => switch (state) {
  PokemonDetailLoading() => 'loading',
  PokemonDetailLoaded() => 'loaded',
  PokemonDetailNotFound() => 'not found',
  PokemonDetailOffline() => 'offline',
  PokemonDetailFailure() => 'failure',
};

void main() {
  group(PokemonDetailState, () {
    PokedexEntry row({String name = 'pikachu'}) => PokedexEntry(
      id: 25,
      name: name,
      spriteUrl: Uri.parse('https://sprites.test/pokemon/25.png'),
      types: const [],
    );

    PokemonDetail detail({String name = 'pikachu'}) => PokemonDetail(
      id: 25,
      name: name,
      spriteUrl: Uri.parse('https://sprites.test/pokemon/25.png'),
      artworkUrl: Uri.parse('https://sprites.test/artwork/25.png'),
      types: const [PokemonType.electric],
      heightMeters: 0.4,
      weightKilograms: 6,
      abilities: const [
        PokemonAbility(name: 'static', isHidden: false),
        PokemonAbility(name: 'lightning-rod', isHidden: true),
      ],
      stats: const PokemonStats(
        hp: 35,
        attack: 55,
        defense: 40,
        specialAttack: 50,
        specialDefense: 50,
        speed: 90,
      ),
    );

    /// One state of each case, all of the Pokémon [id] and of the same row.
    List<PokemonDetailState> everyCase({int id = 25, PokedexEntry? entry}) => [
      PokemonDetailLoading(id: id, entry: entry),
      PokemonDetailLoaded(id: id, detail: detail(), entry: entry),
      PokemonDetailNotFound(id: id, entry: entry),
      PokemonDetailOffline(id: id, entry: entry),
      PokemonDetailFailure(id: id, failure: ServerError(), entry: entry),
    ];

    test('AC-D2 a switch over the five cases is exhaustive', () {
      expect(
        everyCase().map(_caseOf),
        equals(['loading', 'loaded', 'not found', 'offline', 'failure']),
      );
    });

    test('AC-D2 two states of the same case and values are equal', () {
      expect(everyCase(entry: row()), equals(everyCase(entry: row())));
    });

    test('AC-D3 states of different cases are different', () {
      final states = everyCase();

      expect(states.toSet(), hasLength(states.length));
    });

    test('AC-D7 another id makes a different state, in every case', () {
      final others = everyCase(id: 26);

      for (final (index, state) in everyCase().indexed) {
        expect(others[index], isNot(equals(state)));
      }
    });

    test('AC-D7 another row, or none, makes a different state', () {
      final states = everyCase(entry: row());
      final others = [everyCase(entry: row(name: 'raichu')), everyCase()];

      for (final other in others) {
        for (final (index, state) in states.indexed) {
          expect(other[index], isNot(equals(state)));
        }
      }
    });

    test('AC-D1 another detail makes a different loaded state', () {
      expect(
        PokemonDetailLoaded(id: 25, detail: detail(name: 'raichu')),
        isNot(equals(PokemonDetailLoaded(id: 25, detail: detail()))),
      );
    });

    test('AC-D2 another reason makes a different failure state', () {
      expect(
        PokemonDetailFailure(id: 25, failure: RequestTimeout()),
        isNot(equals(PokemonDetailFailure(id: 25, failure: ServerError()))),
      );
    });

    test('AC-D7 props are the id and the row, in every case', () {
      for (final state in everyCase(entry: row())) {
        expect(state.props.take(2), equals(<Object?>[25, row()]));
      }
    });

    test('AC-D1 props of the loaded state end with the detail', () {
      expect(
        PokemonDetailLoaded(id: 25, detail: detail(), entry: row()).props,
        equals(<Object?>[25, row(), detail()]),
      );
    });

    test('AC-D2 props of the failure state end with the reason', () {
      expect(
        PokemonDetailFailure(id: 25, failure: ServerError()).props,
        equals(<Object?>[25, null, ServerError()]),
      );
    });

    test('AC-D2 props of the other cases are only the id and the row', () {
      final states = [
        PokemonDetailLoading(id: 25),
        PokemonDetailNotFound(id: 25),
        PokemonDetailOffline(id: 25),
      ];

      for (final state in states) {
        expect(state.props, equals(<Object?>[25, null]));
      }
    });
  });
}
