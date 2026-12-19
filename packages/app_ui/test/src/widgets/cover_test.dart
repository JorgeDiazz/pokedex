import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(Cover, () {
    const hints = <CoverHint>[
      (keys: ['Tab', '↑', '↓'], action: 'move'),
      (keys: ['Enter'], action: 'open'),
      (keys: ['Esc'], action: 'close'),
    ];

    Widget subject({Widget? sprite, Size size = const Size(760, 560)}) =>
        SizedBox.fromSize(
          size: size,
          child: Cover(
            kicker: 'National index',
            first: sprite == null ? '0001' : '0006',
            last: '1351',
            title: sprite == null ? 'Choose a Pokémon' : 'Charizard',
            hints: hints,
            sprite: sprite,
          ),
        );

    testWidgets('AC-R3 invites to choose and shows the range of numbers', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(find.text('NATIONAL INDEX'), findsOneWidget);
      expect(find.text('0001'), findsOneWidget);
      expect(find.text('1351'), findsOneWidget);
      expect(find.text('CHOOSE A POKÉMON'), findsOneWidget);
    });

    testWidgets('AC-R3 shows the keyboard shortcuts, each key on its cap', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(find.byType(KeyCap), findsNWidgets(5));
      for (final text in ['Tab', '↑', '↓', 'Enter', 'Esc', 'move', 'open']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    for (final theme in testThemes) {
      testWidgets('the first number is in outline and the last one is solid,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(), theme: theme.data);

        expect(
          tester.widget<Text>(find.text('0001')).style?.foreground?.style,
          equals(PaintingStyle.stroke),
        );
        expect(
          tester.widget<Text>(find.text('1351')).style?.color,
          equals(theme.colors.ink),
        );
      });
    }

    testWidgets('its title is a heading and its giant numbers are '
        'decoration for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(
        tester.getSemantics(find.text('CHOOSE A POKÉMON')),
        isSemantics(isHeader: true),
      );
      expect(find.bySemanticsLabel('0001'), findsNothing);
      expect(find.bySemanticsLabel('Tab\n↑\n↓\nmove'), findsOneWidget);
      handle.dispose();
    });

    for (final theme in testThemes) {
      testWidgets('AC-R3 while it previews a row, its number is solid, the '
          'last one hides and the image shows, in the ${theme.name} theme', (
        tester,
      ) async {
        await tester.pumpApp(
          subject(
            sprite: const ColoredBox(
              color: Color(0xFF00FF00),
              key: ValueKey('sprite'),
            ),
          ),
          theme: theme.data,
        );

        expect(find.text('CHARIZARD'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('0006')).style?.color,
          equals(theme.colors.ink),
        );
        expect(
          tester
              .widget<Visibility>(
                find
                    .ancestor(
                      of: find.text('1351'),
                      matching: find.byType(Visibility),
                    )
                    .first,
              )
              .visible,
          isFalse,
        );
        expect(find.byKey(const ValueKey('sprite')), findsOneWidget);
      });
    }

    testWidgets('hides the shortcuts with little height', (tester) async {
      await tester.pumpApp(
        AppDensity(compact: true, child: subject(size: const Size(500, 330))),
      );

      expect(find.byType(KeyCap), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-R8 at 200 % nothing overflows', (tester) async {
      await tester.pumpApp(textScale: 2, subject());

      expect(tester.takeException(), isNull);
    });
  });

  group(KeyCap, () {
    for (final theme in testThemes) {
      testWidgets(
        'writes its key inside an outline, in the ${theme.name} theme',
        (tester) async {
          await tester.pumpApp(const KeyCap('Esc'), theme: theme.data);

          final box = tester.widget<Container>(find.byType(Container));

          expect(find.text('Esc'), findsOneWidget);
          expect(
            (box.decoration! as BoxDecoration).border?.top.color,
            equals(theme.colors.ink),
          );
          expect(
            tester.getSize(find.byType(KeyCap)).height,
            greaterThanOrEqualTo(26),
          );
        },
      );
    }
  });
}
