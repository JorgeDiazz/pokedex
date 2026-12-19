import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(AppType, () {
    test('AC-U4 has the 18 types, with the names of PokéAPI', () {
      expect(
        AppType.values.map((type) => type.name),
        equals([
          'normal',
          'fire',
          'water',
          'electric',
          'grass',
          'ice',
          'fighting',
          'poison',
          'ground',
          'flying',
          'psychic',
          'bug',
          'rock',
          'ghost',
          'dragon',
          'dark',
          'steel',
          'fairy',
        ]),
      );
    });
  });

  group(AppTypePalette, () {
    test('AC-U4 detects a text under 4.5 to 1 over its type color', () {
      const grey = Color(0xFF777777);
      const nearGrey = Color(0xFF999999);
      final palette = AppTypePalette.light.copyWith(
        colors: [
          const TypeColors(
            accent: grey,
            onAccent: nearGrey,
            field: grey,
            onField: Color(0xFF000000),
          ),
          for (final type in AppType.values.skip(1)) AppTypePalette.light[type],
        ],
      );

      expect(
        lowContrast(palette),
        equals(['the text over the accent of normal']),
      );
    });

    test('AC-U4 detects a text under 4.5 to 1 over the field of a type', () {
      final fire = AppTypePalette.dark[AppType.fire];
      final palette = AppTypePalette.dark.copyWith(
        colors: [
          for (final type in AppType.values)
            if (type == AppType.fire)
              TypeColors(
                accent: fire.accent,
                onAccent: fire.onAccent,
                field: fire.field,
                onField: fire.onAccent,
              )
            else
              AppTypePalette.dark[type],
        ],
      );

      expect(lowContrast(palette), equals(['the text over the field of fire']));
    });

    test('AC-U4 the text of the 18 types keeps 4.5 to 1 in the light '
        'theme', () {
      expect(lowContrast(AppTypePalette.light), isEmpty);
    });

    test('AC-U4 the text of the 18 types keeps 4.5 to 1 in the dark '
        'theme', () {
      expect(lowContrast(AppTypePalette.dark), isEmpty);
    });

    test('AC-U4 white or the ink alone would not do for every type', () {
      const white = Color(0xFFFFFFFF);
      final whiteOnBright = [
        for (final type in AppType.values)
          contrastRatio(white, AppTypePalette.light[type].accent),
      ];
      final inkOnDeep = [
        for (final type in AppType.values)
          contrastRatio(AppColors.light.ink, AppTypePalette.dark[type].field),
      ];

      expect(whiteOnBright, everyElement(lessThan(minimumContrast)));
      expect(inkOnDeep, everyElement(lessThan(minimumContrast)));
    });

    test('AC-U4 the dark field of a type is deeper than its accent', () {
      for (final type in AppType.values) {
        final colors = AppTypePalette.dark[type];

        expect(
          colors.field.computeLuminance(),
          lessThan(colors.accent.computeLuminance()),
          reason: type.name,
        );
      }
    });

    test('AC-U4 the accent of a type is the same in both themes', () {
      for (final type in AppType.values) {
        expect(
          AppTypePalette.dark[type].accent,
          equals(AppTypePalette.light[type].accent),
          reason: type.name,
        );
      }
    });

    test('AC-U4 the colors of the 18 types are the ones of the design '
        'reference', () {
      final rows = RegExp(
        r'^\| `(\w+)` \| `#(\w{6})` \| [\d,]+ \| `#(\w{6})` \| [\d,]+ \|$',
        multiLine: true,
      ).allMatches(File('../../design/tokens.md').readAsStringSync());
      int rgb(Color color) => color.toARGB32() & 0xFFFFFF;

      expect(rows, hasLength(AppType.values.length));
      for (final row in rows) {
        final type = AppType.values.byName(row.group(1)!);

        expect(
          rgb(AppTypePalette.light[type].accent),
          equals(int.parse(row.group(2)!, radix: 16)),
          reason: type.name,
        );
        expect(
          rgb(AppTypePalette.dark[type].field),
          equals(int.parse(row.group(3)!, radix: 16)),
          reason: type.name,
        );
      }
    });

    testWidgets('AC-U1 of reads the palette that the theme carries', (
      tester,
    ) async {
      late AppTypePalette palette;

      await tester.pumpApp(
        theme: AppTheme.dark,
        Builder(
          builder: (context) {
            palette = AppTypePalette.of(context);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(palette, same(AppTypePalette.dark));
    });

    for (final (brightness, expected) in [
      (Brightness.light, AppTypePalette.light),
      (Brightness.dark, AppTypePalette.dark),
    ]) {
      testWidgets('AC-U1 of falls back to the ${brightness.name} palette '
          'under a theme without one', (tester) async {
        late AppTypePalette palette;

        await tester.pumpApp(
          theme: ThemeData(brightness: brightness),
          Builder(
            builder: (context) {
              palette = AppTypePalette.of(context);
              return const SizedBox.shrink();
            },
          ),
        );

        expect(palette, same(expected));
      });
    }

    test('AC-U1 lerp goes from the field of one theme to the other', () {
      final start = AppTypePalette.light.lerp(AppTypePalette.dark, 0);
      final end = AppTypePalette.light.lerp(AppTypePalette.dark, 1);

      expect(start[AppType.water], equals(AppTypePalette.light[AppType.water]));
      expect(end[AppType.water], equals(AppTypePalette.dark[AppType.water]));
    });

    test('AC-U1 lerp to nothing keeps the palette', () {
      expect(AppTypePalette.light.lerp(null, 0.5), same(AppTypePalette.light));
    });

    test('copyWith without colors keeps the ones it had', () {
      final copy = AppTypePalette.light.copyWith();

      expect(copy[AppType.fairy], equals(AppTypePalette.light[AppType.fairy]));
    });
  });

  group(TypeColors, () {
    test('supports value equality', () {
      const one = TypeColors(
        accent: Color(0xFF111111),
        onAccent: Color(0xFF222222),
        field: Color(0xFF333333),
        onField: Color(0xFF444444),
      );
      const other = TypeColors(
        accent: Color(0xFF111111),
        onAccent: Color(0xFF222222),
        field: Color(0xFF333333),
        onField: Color(0xFF444444),
      );

      expect(one, equals(other));
      expect(one.hashCode, equals(other.hashCode));
      expect(one, isNot(equals(AppTypePalette.light[AppType.fire])));
    });
  });
}
