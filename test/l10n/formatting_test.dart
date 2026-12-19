import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

void main() {
  group('PokedexFormatting', () {
    final english = lookupAppLocalizations(const Locale('en'));
    final spanish = lookupAppLocalizations(const Locale('es'));

    test('AC-L2 makes a name readable', () {
      expect(english.readableName('mr-mime'), equals('Mr Mime'));
      expect(english.readableName('pikachu'), equals('Pikachu'));
    });

    test('AC-L2 writes a number with four digits at least', () {
      expect(english.number(25), equals('#0025'));
      expect(english.number(10001), equals('#10001'));
    });

    test('AC-I2 writes a measure in the way of the language', () {
      expect(english.measure(1.7), equals('1.7'));
      expect(spanish.measure(90.5), equals('90,5'));
    });

    for (final l10n in [english, spanish]) {
      test('AC-I2 every type has a name of its own in ${l10n.localeName}', () {
        final names = PokemonType.values.map(l10n.typeName).toSet();

        expect(names, hasLength(PokemonType.values.length));
      });

      test('AC-N2 every failure has a reason of its own in '
          '${l10n.localeName}', () {
        const failures = <PokedexFailure>[
          NoConnection(),
          RequestTimeout(),
          NotFound(),
          ServerError(),
          UnexpectedResponse(),
        ];

        expect(failures.map(l10n.reason).toSet(), hasLength(failures.length));
      });

      test('AC-I2 names the six stats in ${l10n.localeName}', () {
        const stats = PokemonStats(
          hp: 1,
          attack: 2,
          defense: 3,
          specialAttack: 4,
          specialDefense: 5,
          speed: 6,
        );

        final named = l10n.namedStats(stats);

        expect(named.map((stat) => stat.$2), equals([1, 2, 3, 4, 5, 6]));
        expect(named.map((stat) => stat.$1).toSet(), hasLength(6));
      });
    }
  });
}
