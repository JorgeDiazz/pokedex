import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(Masthead, () {
    Widget subject({bool busy = false, bool entrance = true, Widget? action}) =>
        SizedBox(
          width: 390,
          child: Masthead(
            title: 'Pokédex',
            counter: '1351 Pokémon · 8 of 1351 opened',
            busy: busy,
            entrance: entrance,
            action: action,
          ),
        );

    double ruleScale(WidgetTester tester) => tester
        .widget<Transform>(
          find.ancestor(
            of: find.byType(ProgressRule),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .entry(0, 0);

    for (final (width, scale) in [(390.0, 1.0), (390.0, 2.0), (1000.0, 2.0)]) {
      testWidgets('AC-R8 its action at 48 overlaps neither the title nor the '
          'counter, $width wide with the text at ${scale * 100} %', (
        tester,
      ) async {
        await tester.pumpApp(
          textScale: scale,
          SizedBox(
            width: width,
            child: Masthead(
              title: 'Pokédex',
              counter: '1351 Pokémon · 8 of 1351 opened',
              action: AppIconButton(
                icon: AppIcons.refresh,
                semanticLabel: 'Refresh',
                onPressed: () {},
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          textsUnder(
            tester,
            find.byType(AppIconButton),
            find.descendant(
              of: find.byType(Masthead),
              matching: find.byType(RichText),
            ),
          ),
          isEmpty,
        );
      });
    }

    testWidgets('AC-L15 shows the title and the counter of what has been '
        'opened, in capitals', (tester) async {
      await tester.pumpApp(subject());

      expect(find.text('POKÉDEX'), findsOneWidget);
      expect(find.text('1351 POKÉMON · 8 OF 1351 OPENED'), findsOneWidget);
    });

    testWidgets('its title is a heading for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(
        tester.getSemantics(find.text('POKÉDEX')),
        isSemantics(label: 'POKÉDEX', isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('shows its action at the end of the title', (tester) async {
      await tester.pumpApp(
        subject(
          action: AppIconButton(
            icon: AppIcons.refresh,
            semanticLabel: 'Refresh',
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.getCenter(find.byType(AppIconButton)).dx,
        greaterThan(tester.getCenter(find.text('POKÉDEX')).dx),
      );
    });

    testWidgets('AC-M4 draws its rule from left to right in 600 ms when it '
        'first appears', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      final atFirst = ruleScale(tester);
      await tester.pump(AppMotion.standard.slow);

      expect(atFirst, equals(0));
      expect(ruleScale(tester), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 is at rest from the first frame under reduced '
        'motion', (tester) async {
      await tester.pumpApp(subject());

      expect(ruleScale(tester), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('is at rest from the first frame without its entrance', (
      tester,
    ) async {
      await tester.pumpApp(subject(entrance: false), reducedMotion: false);

      expect(ruleScale(tester), equals(1));
    });

    testWidgets('its rule sweeps while the list refreshes', (tester) async {
      await tester.pumpApp(subject(busy: true));

      expect(
        tester.widget<ProgressRule>(find.byType(ProgressRule)).busy,
        isTrue,
      );
    });

    testWidgets('AC-R8 does not overflow at 200 %, compact or not', (
      tester,
    ) async {
      for (final compact in [false, true]) {
        await tester.pumpApp(
          textScale: 2,
          AppDensity(compact: compact, child: subject()),
        );

        expect(tester.takeException(), isNull);
      }
    });
  });
}
