import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(StatRadar, () {
    final fire = AppTypePalette.light[AppType.fire];
    final flying = AppTypePalette.light[AppType.flying];
    const names = ['HP', 'Attack', 'Defense', 'Speed', 'Sp. Def', 'Sp. Atk'];

    Widget subject({
      List<int> values = const [78, 84, 78, 100, 85, 109],
      double width = 350,
      Duration delay = Duration.zero,
    }) => SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.only(top: 200),
        child: StatRadar(
          axes: [
            for (final (index, value) in values.indexed)
              RadarAxis(
                label: names[index],
                value: value,
                semanticLabel:
                    '${names[index]}, $value'
                    '${value > 150 ? ', over the scale' : ''}',
              ),
          ],
          primary: fire,
          secondary: flying,
          infoLabel: 'How to read the radar',
          scaleTitle: 'Scale of the radar',
          ringLabels: const ['inner line', 'middle line', 'edge'],
          overScaleNote: 'over 150',
          delay: delay,
        ),
      ),
    );

    testWidgets('AC-D6 writes the value and the name of each of the six '
        'axes', (tester) async {
      await tester.pumpApp(subject());

      for (final text in [...names, '78', '84', '100', '85', '109']) {
        expect(find.text(text), findsAtLeast(1), reason: text);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-D6 the first axis goes over the chart, the fourth '
        'under it and the others at its sides', (tester) async {
      await tester.pumpApp(subject());
      final chart = tester.getRect(
        find.descendant(
          of: find.byType(StatRadar),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
      );

      expect(tester.getRect(find.text('HP')).bottom, lessThan(chart.top));
      expect(tester.getRect(find.text('Speed')).top, greaterThan(chart.bottom));
      expect(
        tester.getRect(find.text('Attack')).left,
        greaterThan(chart.right),
      );
      expect(tester.getRect(find.text('Sp. Atk')).right, lessThan(chart.left));
    });

    testWidgets('screen readers get each axis as one phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      for (final (index, value) in const [78, 84, 78, 100, 85, 109].indexed) {
        expect(
          find.bySemanticsLabel('${names[index]}, $value'),
          findsOneWidget,
        );
      }
      handle.dispose();
    });

    testWidgets('AC-D6 the info button opens the scale, with the value of '
        'each ring', (tester) async {
      await tester.pumpApp(subject());

      await tester.tap(find.byType(InfoTip));
      await tester.pumpAndSettle();

      expect(find.text('SCALE OF THE RADAR'), findsOneWidget);
      for (final text in ['50', 'inner line', 'middle line', '150', 'edge']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-D6 the outer ring follows the value it is given', (
      tester,
    ) async {
      await tester.pumpApp(
        SizedBox(
          width: 350,
          child: Padding(
            padding: const EdgeInsets.only(top: 200),
            child: StatRadar(
              axes: [
                for (final name in names)
                  RadarAxis(label: name, value: 10, semanticLabel: name),
              ],
              primary: fire,
              infoLabel: 'How to read the radar',
              scaleTitle: 'Scale',
              ringLabels: const ['inner', 'middle', 'edge'],
              overScaleNote: 'over 90',
              ring: 90,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(InfoTip));
      await tester.pumpAndSettle();

      for (final value in ['30', '60', '90']) {
        expect(find.text(value), findsOneWidget);
      }
    });

    testWidgets('AC-D6 while the scale is open the chart marks its rings, '
        'and stops when it closes', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(InfoTip));
      await tester.pump();
      final marking = tester.hasRunningAnimations;
      await tester.pumpAndSettle();
      await tester.tap(find.byType(InfoTip));
      await tester.pump();
      final unmarking = tester.hasRunningAnimations;
      await tester.pumpAndSettle();

      expect(marking, isTrue);
      expect(unmarking, isTrue);
      expect(find.text('SCALE OF THE RADAR'), findsNothing);
    });

    testWidgets('says nothing about the scale when every value fits in '
        'it', (tester) async {
      await tester.pumpApp(subject());

      expect(find.text('OVER 150'), findsNothing);
    });

    for (final theme in testThemes) {
      testWidgets(
        'AC-D6 a value over the outer ring is noted next to the '
        'info button, and its figure is inverted, in the ${theme.name} theme',
        (tester) async {
          await tester.pumpApp(
            subject(values: const [106, 110, 90, 130, 90, 154]),
            theme: theme.data,
          );

          expect(find.text('OVER 150'), findsOneWidget);
          expect(
            tester.widget<Text>(find.text('154')).style?.color,
            equals(theme.colors.paper),
          );
          expect(
            tester.widget<Text>(find.text('130')).style?.color,
            equals(theme.colors.ink),
          );
        },
      );
    }

    testWidgets('AC-M2 the shape grows while the figures count up, and '
        'all of it ends within 900 ms', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      expect(find.text('109'), findsNothing);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pump(AppMotion.longest);

      expect(find.text('109'), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 under reduced motion the shape and the figures are '
        'simply there', (tester) async {
      await tester.pumpApp(subject(delay: const Duration(milliseconds: 300)));

      expect(find.text('109'), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    for (final (compact, width, scale) in [
      (false, 350.0, 1.0),
      (false, 350.0, 2.0),
      (false, 600.0, 2.0),
      (true, 350.0, 1.0),
      (true, 350.0, 2.0),
    ]) {
      testWidgets('AC-R8 its info button at 48 overlaps no value nor name of '
          'an axis${compact ? ', compact,' : ''} $width wide with the text '
          'at ${scale * 100} %', (tester) async {
        await tester.pumpApp(
          textScale: scale,
          AppDensity(
            compact: compact,
            child: subject(
              width: width,
              values: const [255, 84, 78, 100, 85, 160],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          textsUnder(
            tester,
            find.byType(InfoTip),
            find.descendant(
              of: find.byType(StatRadar),
              matching: find.byType(RichText),
            ),
          ).where((line) => !line.startsWith('i:') && !line.startsWith('OVER')),
          isEmpty,
        );
      });
    }

    testWidgets('AC-R8 its info button is a control of 48', (tester) async {
      await tester.pumpApp(subject());

      expect(undersizedControls(tester), isEmpty);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('AC-R8 when the radar shrinks to fit the text at 200 %, its '
        'info button keeps its size of 48', (tester) async {
      await tester.pumpApp(textScale: 2, subject(width: 300));

      expect(
        tester.getSize(find.byType(StatRadar)).width,
        lessThanOrEqualTo(300),
      );
      expect(undersizedControls(tester), isEmpty);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('AC-R8 at 200 %, in a narrow pane and compact, it shrinks '
        'instead of overflowing', (tester) async {
      for (final compact in [false, true]) {
        await tester.pumpApp(
          textScale: 2,
          AppDensity(
            compact: compact,
            child: subject(
              width: 300,
              values: const [106, 110, 90, 130, 90, 154],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(StatRadar)).width, equals(300));
      }
    });

    testWidgets('the chart is never wider than 176 with little height, nor '
        'than the width it is given', (tester) async {
      Size chart() => tester.getSize(
        find.descendant(
          of: find.byType(StatRadar),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
      );
      await tester.pumpApp(
        AppDensity(compact: true, child: subject(width: 700)),
      );
      final compact = chart().width;

      await tester.pumpApp(
        SizedBox(
          width: 700,
          child: Padding(
            padding: const EdgeInsets.only(top: 200),
            child: StatRadar(
              axes: [
                for (final name in names)
                  RadarAxis(label: name, value: 10, semanticLabel: name),
              ],
              primary: fire,
              infoLabel: 'How to read the radar',
              scaleTitle: 'Scale',
              ringLabels: const ['inner', 'middle', 'edge'],
              overScaleNote: 'over 150',
              maxChartWidth: 100,
            ),
          ),
        ),
      );

      expect(compact, equals(176));
      expect(chart().width, equals(100));
    });

    testWidgets('the chart is as wide as the design draws it on a phone', (
      tester,
    ) async {
      await tester.pumpApp(subject());
      final chart = tester.getSize(
        find.descendant(
          of: find.byType(StatRadar),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
      );

      expect(chart.width, equals(350 - 76 * 2));
      expect(chart.height, closeTo(chart.width * 208 / 180, 0.01));
    });
  });
}
