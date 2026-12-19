import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(Entrance, () {
    const child = SizedBox.square(dimension: 40, key: ValueKey('child'));
    final target = find.byKey(const ValueKey('child'));

    double opacityOf(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(Entrance),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    testWidgets('AC-M4 rises 12 px while it fades in, in 250 ms', (
      tester,
    ) async {
      await tester.pumpApp(const Entrance(child: child), reducedMotion: false);
      final start = tester.getTopLeft(target).dy;
      final startOpacity = opacityOf(tester);

      await tester.pump(AppMotion.standard.base);

      expect(startOpacity, equals(0));
      expect(opacityOf(tester), equals(1));
      expect(start - tester.getTopLeft(target).dy, equals(AppMotion.rise));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M4 waits for its delay before it starts', (tester) async {
      const delay = Duration(milliseconds: 120);
      await tester.pumpApp(
        const Entrance(delay: delay, child: child),
        reducedMotion: false,
      );

      await tester.pump(delay);
      final afterTheDelay = opacityOf(tester);
      await tester.pump(AppMotion.standard.base);

      expect(afterTheDelay, equals(0));
      expect(opacityOf(tester), equals(1));
    });

    testWidgets('AC-M5 under reduced motion it only fades, in 150 ms, '
        'without delay or movement', (tester) async {
      await tester.pumpApp(
        const Entrance(delay: Duration(milliseconds: 300), child: child),
      );
      final start = tester.getTopLeft(target);

      await tester.pump(AppMotion.lessMotion.quick ~/ 2);
      final halfWay = opacityOf(tester);
      final middle = tester.getTopLeft(target);
      await tester.pump(AppMotion.lessMotion.quick ~/ 2);

      expect(halfWay, inExclusiveRange(0, 1));
      expect(middle, equals(start));
      expect(opacityOf(tester), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('G-U6 a slide never animates opacity', (tester) async {
      await tester.pumpApp(
        const Entrance(style: EntranceStyle.slide, child: child),
        reducedMotion: false,
      );

      for (final animatedOpacity in [FadeTransition, Opacity]) {
        expect(
          find.descendant(
            of: find.byType(Entrance),
            matching: find.byType(animatedOpacity),
          ),
          findsNothing,
        );
      }
    });

    testWidgets('a pop grows from a little smaller', (tester) async {
      await tester.pumpApp(
        const Entrance(style: EntranceStyle.pop, child: child),
        reducedMotion: false,
      );
      final scale = tester
          .widget<ScaleTransition>(
            find.descendant(
              of: find.byType(Entrance),
              matching: find.byType(ScaleTransition),
            ),
          )
          .scale;

      final start = scale.value;
      await tester.pumpAndSettle();

      expect(start, equals(0.8));
      expect(scale.value, equals(1));
    });

    testWidgets('takes the duration and the distance it is given', (
      tester,
    ) async {
      const duration = Duration(milliseconds: 150);
      await tester.pumpApp(
        const Entrance(duration: duration, distance: 4, child: child),
        reducedMotion: false,
      );
      final start = tester.getTopLeft(target).dy;

      await tester.pump(duration);

      expect(start - tester.getTopLeft(target).dy, equals(4));
      expect(await tester.comesToRest(), isTrue);
    });
  });
}
