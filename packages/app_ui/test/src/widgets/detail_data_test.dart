import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(TypeChip, () {
    final fire = AppTypePalette.light[AppType.fire];

    testWidgets('writes the name of the type, in capitals', (tester) async {
      await tester.pumpApp(TypeChip(label: 'Fire', colors: fire));

      expect(find.text('FIRE'), findsOneWidget);
    });

    for (final theme in testThemes) {
      for (final type in AppType.values) {
        testWidgets('AC-U4 writes over the color of ${type.name} with the '
            'text color of that type, in the ${theme.name} theme', (
          tester,
        ) async {
          final colors = theme.palette[type];
          await tester.pumpApp(
            TypeChip(label: type.name, colors: colors),
            theme: theme.data,
          );

          final drawn = tester
              .widget<Text>(find.text(type.name.toUpperCase()))
              .style
              ?.color;
          final box = tester.widget<Container>(find.byType(Container)).color;

          expect(box, equals(colors.accent));
          expect(drawn, equals(colors.onAccent));
          expect(
            contrastRatio(drawn ?? colors.accent, box ?? colors.onAccent),
            greaterThanOrEqualTo(minimumContrast),
          );
        });
      }
    }

    testWidgets('is 38 tall, and 24 when compact', (tester) async {
      await tester.pumpApp(TypeChip(label: 'Fire', colors: fire));
      final regular = tester.getSize(find.byType(TypeChip)).height;

      await tester.pumpApp(
        AppDensity(
          compact: true,
          child: TypeChip(label: 'Fire', colors: fire),
        ),
      );

      expect(regular, equals(38));
      expect(tester.getSize(find.byType(TypeChip)).height, equals(24));
    });

    testWidgets('AC-R8 a long name at 200 % wraps instead of overflowing', (
      tester,
    ) async {
      await tester.pumpApp(
        textScale: 2,
        SizedBox(
          width: 120,
          child: TypeChip(label: 'Electric and more', colors: fire),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group(SectionLabel, () {
    testWidgets('is a heading in capitals', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const SectionLabel('Abilities'));

      expect(
        tester.getSemantics(find.text('ABILITIES')),
        isSemantics(label: 'ABILITIES', isHeader: true),
      );
      handle.dispose();
    });
  });

  group(Metric, () {
    const subject = SizedBox(
      width: 160,
      child: Metric(label: 'Height', value: '1.7', unit: 'm'),
    );

    testWidgets('AC-D1 shows the figure with its unit under its heading', (
      tester,
    ) async {
      await tester.pumpApp(subject);

      expect(find.text('HEIGHT'), findsOneWidget);
      expect(find.text('1.7 m', findRichText: true), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('HEIGHT')).dy,
        lessThan(tester.getTopLeft(find.byType(RichText).last).dy),
      );
    });

    testWidgets('screen readers get the heading, the figure and the unit '
        'as one phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject);

      expect(find.bySemanticsLabel('HEIGHT\n1.7 m'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('puts the heading beside the figure when compact', (
      tester,
    ) async {
      await tester.pumpApp(const AppDensity(compact: true, child: subject));

      expect(
        tester.getTopLeft(find.byType(RichText).last).dx,
        greaterThan(tester.getTopRight(find.text('HEIGHT')).dx),
      );
    });

    testWidgets('AC-R8 a long figure at 200 % shrinks to the width', (
      tester,
    ) async {
      await tester.pumpApp(
        textScale: 2,
        const SizedBox(
          width: 120,
          child: Metric(label: 'Weight', value: '999.9', unit: 'kg'),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group(Ability, () {
    testWidgets('AC-D1 shows the name as it is given', (tester) async {
      await tester.pumpApp(const Ability(name: 'Solar Power'));

      expect(find.text('Solar Power'), findsOneWidget);
      expect(find.byType(Container), findsNothing);
    });

    for (final theme in testThemes) {
      testWidgets('shows its tag in capitals, inside an outline,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          const Ability(name: 'Solar Power', tag: 'hidden'),
          theme: theme.data,
        );

        final box = tester.widget<Container>(find.byType(Container));

        expect(find.text('HIDDEN'), findsOneWidget);
        expect(
          (box.decoration! as BoxDecoration).border?.top.color,
          equals(theme.colors.inkSoft),
        );
      });
    }

    testWidgets('screen readers get the name and the tag together', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const Ability(name: 'Solar Power', tag: 'hidden'));

      expect(find.bySemanticsLabel('Solar Power\nHIDDEN'), findsOneWidget);
      handle.dispose();
    });
  });
}
