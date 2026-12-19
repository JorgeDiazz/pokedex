import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/pump_app.dart';

void main() {
  group('contrastRatio', () {
    test('AC-U4 gives 21 for black on white', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);

      expect(contrastRatio(black, white), closeTo(21, 0.01));
    });

    test('AC-U4 gives the same ratio in either order', () {
      const ink = Color(0xFF141A15);
      const fire = Color(0xFFFE8F5B);

      expect(contrastRatio(ink, fire), equals(contrastRatio(fire, ink)));
    });

    test('AC-U4 gives 1 for a color on itself', () {
      const fire = Color(0xFFFE8F5B);

      expect(contrastRatio(fire, fire), equals(1));
    });
  });

  group(AppColors, () {
    for (final (name, colors) in [
      ('light', AppColors.light),
      ('dark', AppColors.dark),
    ]) {
      test('AC-R8 the $name text keeps 4.5 to 1 on every surface', () {
        final ratios = [
          for (final surface in [
            colors.paper,
            colors.paperDim,
            colors.paperDeep,
          ])
            for (final text in [colors.ink, colors.inkSoft])
              contrastRatio(text, surface),
          contrastRatio(colors.paper, colors.ink),
        ];

        expect(ratios, everyElement(greaterThanOrEqualTo(minimumContrast)));
      });
    }

    test('AC-U1 the neutral colors of both themes are the ones of the '
        'design reference', () {
      final rows = {
        for (final row in RegExp(
          r'^\| `(\w+)` \| `#(\w{6})` \| `#(\w{6})` \|',
          multiLine: true,
        ).allMatches(File('../../design/tokens.md').readAsStringSync()))
          row.group(1)!: (
            int.parse(row.group(2)!, radix: 16),
            int.parse(row.group(3)!, radix: 16),
          ),
      };
      int rgb(Color color) => color.toARGB32() & 0xFFFFFF;
      (int, int) both(Color Function(AppColors colors) role) =>
          (rgb(role(AppColors.light)), rgb(role(AppColors.dark)));

      expect(
        rows,
        equals({
          'paper': both((colors) => colors.paper),
          'paperDim': both((colors) => colors.paperDim),
          'paperDeep': both((colors) => colors.paperDeep),
          'rule': both((colors) => colors.rule),
          'ink': both((colors) => colors.ink),
          'inkSoft': both((colors) => colors.inkSoft),
        }),
      );
    });

    testWidgets('AC-U1 of reads the colors that the theme carries', (
      tester,
    ) async {
      late AppColors colors;

      await tester.pumpApp(
        theme: AppTheme.dark,
        Builder(
          builder: (context) {
            colors = AppColors.of(context);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(colors, same(AppColors.dark));
    });

    for (final (brightness, expected) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      testWidgets('AC-U1 of falls back to the ${brightness.name} set under '
          'a theme without the colors', (tester) async {
        late AppColors colors;

        await tester.pumpApp(
          theme: ThemeData(brightness: brightness),
          Builder(
            builder: (context) {
              colors = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        );

        expect(colors, same(expected));
      });
    }

    test('AC-U1 lerp goes from one theme to the other', () {
      final start = AppColors.light.lerp(AppColors.dark, 0);
      final end = AppColors.light.lerp(AppColors.dark, 1);

      expect(start.paper, equals(AppColors.light.paper));
      expect(end.ink, equals(AppColors.dark.ink));
      expect(end.rule, equals(AppColors.dark.rule));
    });

    test('AC-U1 lerp to nothing keeps the colors', () {
      expect(AppColors.light.lerp(null, 0.5), same(AppColors.light));
    });

    test('copyWith replaces only what it is given', () {
      const red = Color(0xFFFF0000);

      final changed = AppColors.light.copyWith(ink: red);

      expect(changed.ink, equals(red));
      expect(changed.paper, equals(AppColors.light.paper));
      expect(changed.paperDim, equals(AppColors.light.paperDim));
      expect(changed.paperDeep, equals(AppColors.light.paperDeep));
      expect(changed.rule, equals(AppColors.light.rule));
      expect(changed.inkSoft, equals(AppColors.light.inkSoft));
    });

    test('copyWith can replace every color', () {
      const red = Color(0xFFFF0000);

      final changed = AppColors.light.copyWith(
        paper: red,
        paperDim: red,
        paperDeep: red,
        rule: red,
        inkSoft: red,
      );

      expect([
        changed.paper,
        changed.paperDim,
        changed.paperDeep,
        changed.rule,
        changed.inkSoft,
      ], everyElement(equals(red)));
    });
  });
}
