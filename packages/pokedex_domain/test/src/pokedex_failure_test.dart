// The failures are built without `const` on purpose: two constants are the
// same object, and that would hide a broken equality.
// ignore_for_file: prefer_const_constructors

import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

/// Names the case of [failure] with a `switch` that has no default.
///
/// It stops compiling as soon as the hierarchy gets a case that is not one
/// of the five of AC-N2, or loses one of them.
String _caseOf(PokedexFailure failure) => switch (failure) {
  NoConnection() => 'no connection',
  RequestTimeout() => 'timeout',
  NotFound() => 'not found',
  ServerError() => 'server error',
  UnexpectedResponse() => 'unexpected response',
};

void main() {
  group(PokedexFailure, () {
    List<PokedexFailure> everyCase() => [
      NoConnection(),
      RequestTimeout(),
      NotFound(),
      ServerError(),
      UnexpectedResponse(),
    ];

    test('AC-N2 a switch over the five cases is exhaustive', () {
      final cases = everyCase().map(_caseOf);

      expect(
        cases,
        equals([
          'no connection',
          'timeout',
          'not found',
          'server error',
          'unexpected response',
        ]),
      );
    });

    test('AC-N2 two failures of the same case are equal', () {
      expect(everyCase(), equals(everyCase()));
    });

    test('AC-N2 failures of different cases are different', () {
      expect(everyCase().toSet(), hasLength(5));
    });

    test('AC-N2 every case can be thrown and caught as a $PokedexFailure', () {
      for (final failure in everyCase()) {
        expect(
          () => throw failure,
          throwsA(allOf(isA<PokedexFailure>(), isA<Exception>())),
        );
      }
    });
  });
}
