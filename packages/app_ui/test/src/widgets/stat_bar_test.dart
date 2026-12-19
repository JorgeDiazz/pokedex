import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  const style = TextStyle(fontSize: 20);

  group(CountUp, () {
    testWidgets('AC-M2 counts up to its value in 600 ms', (tester) async {
      await tester.pumpApp(
        const CountUp(value: 100, style: style),
        reducedMotion: false,
      );
      int shown() => int.parse(tester.widget<Text>(find.byType(Text)).data!);

      final atFirst = shown();
      await tester.pump(AppMotion.standard.slow ~/ 2);
      final halfWay = shown();
      await tester.pump(AppMotion.standard.slow ~/ 2);

      expect(atFirst, isZero);
      expect(halfWay, inExclusiveRange(50, 100));
      expect(shown(), equals(100));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M4 waits for its delay before it counts', (tester) async {
      const delay = Duration(milliseconds: 200);
      await tester.pumpApp(
        const CountUp(value: 100, style: style, delay: delay),
        reducedMotion: false,
      );

      await tester.pump(delay);

      expect(find.text('0'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
    });

    testWidgets('AC-M5 shows its value at once under reduced motion', (
      tester,
    ) async {
      await tester.pumpApp(const CountUp(value: 100, style: style));

      expect(find.text('100'), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });
  });

  group(StatBar, () {
    final accent = AppTypePalette.light[AppType.fire].accent;

    Widget subject({
      double width = 350,
      int value = 102,
      Duration delay = Duration.zero,
    }) => SizedBox(
      width: width,
      child: StatBar(
        label: 'Special attack',
        value: value,
        color: accent,
        semanticLabel: 'Special attack, $value of 255',
        delay: delay,
      ),
    );

    Finder track() => find.descendant(
      of: find.byType(StatBar),
      matching: find.byType(CustomPaint),
    );

    testWidgets('AC-D6 writes the name and the value next to the bar', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(find.text('Special attack'), findsOneWidget);
      expect(find.text('102'), findsOneWidget);
      expect(tester.getSize(find.byType(StatBar)).height, equals(34));
      expect(tester.getSize(track()).height, equals(14));
    });

    testWidgets('screen readers get the name, the value and the maximum as '
        'one phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(find.bySemanticsLabel('Special attack, 102 of 255'), findsOne);
      expect(find.bySemanticsLabel('102'), findsNothing);
      handle.dispose();
    });

    testWidgets('AC-M2 the bar fills on the spring while the number counts '
        'up, and both end within 900 ms', (tester) async {
      await tester.pumpApp(
        subject(delay: AppMotion.standard.statStagger * 5),
        reducedMotion: false,
      );

      expect(find.text('0'), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pump(AppMotion.longest);

      expect(find.text('102'), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 the bar and the number are simply there under '
        'reduced motion', (tester) async {
      await tester.pumpApp(subject(delay: const Duration(milliseconds: 200)));

      expect(find.text('102'), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-R8 with large text the bar goes under the name '
        'instead of squeezing it', (tester) async {
      await tester.pumpApp(subject());
      final sideBySide =
          tester.getTopLeft(track()).dy <
          tester.getBottomLeft(find.text('Special attack')).dy;

      await tester.pumpApp(textScale: 2, subject());

      expect(sideBySide, isTrue);
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(track()).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.text('Special attack')).dy,
        ),
      );
      expect(tester.getSize(track()).width, equals(350));
    });

    testWidgets('a value over the maximum fills the bar and no more', (
      tester,
    ) async {
      await tester.pumpApp(subject(value: 999));

      expect(tester.takeException(), isNull);
      expect(find.text('999'), findsOneWidget);
    });

    testWidgets('is 20 tall with a track of 9 when compact', (tester) async {
      await tester.pumpApp(AppDensity(compact: true, child: subject()));

      expect(tester.getSize(find.byType(StatBar)).height, equals(20));
      expect(tester.getSize(track()).height, equals(9));
    });

    testWidgets('fills from the right where text runs right to left', (
      tester,
    ) async {
      await tester.pumpApp(
        Directionality(textDirection: TextDirection.rtl, child: subject()),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(track()).dx,
        lessThan(tester.getTopLeft(find.text('Special attack')).dx),
      );
    });

    testWidgets('repaints when its value changes', (tester) async {
      await tester.pumpApp(subject());

      await tester.pumpApp(subject(value: 40));

      expect(find.text('40'), findsOneWidget);
    });
  });

  group(StatTotal, () {
    const subject = SizedBox(
      width: 350,
      child: StatTotal(label: 'Total', value: 534, semanticLabel: 'Total, 534'),
    );

    testWidgets('AC-D6 shows the word and, at the end, the sum', (
      tester,
    ) async {
      await tester.pumpApp(subject);

      expect(find.text('TOTAL'), findsOneWidget);
      expect(find.text('534'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('534')).dx,
        closeTo(testMargin + 350, 0.5),
      );
    });

    testWidgets('screen readers get the word and the sum as one phrase', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject);

      expect(find.bySemanticsLabel('Total, 534'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('AC-R8 does not overflow at 200 % in a narrow pane, compact '
        'or not', (tester) async {
      for (final compact in [false, true]) {
        await tester.pumpApp(
          textScale: 2,
          AppDensity(
            compact: compact,
            child: const SizedBox(
              width: 200,
              child: StatTotal(
                label: 'Total',
                value: 1125,
                semanticLabel: 'Total, 1125',
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      }
    });
  });
}
