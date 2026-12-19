import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(FitText, () {
    const style = TextStyle(fontSize: 40);

    testWidgets('AC-R8 shrinks a text that is wider than its box instead of '
        'overflowing or cutting it', (tester) async {
      await tester.pumpApp(
        const SizedBox(
          width: 120,
          child: FitText('A very long display name', style: style),
        ),
      );

      final drawn = tester.getSize(find.byType(FitText));
      final natural = tester.getSize(find.text('A very long display name'));

      expect(tester.takeException(), isNull);
      expect(drawn.width, equals(120));
      expect(natural.width, greaterThan(120));
      expect(drawn.height, lessThan(natural.height));
    });

    testWidgets('keeps a text that fits at its full size', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 400, child: FitText('Abc', style: style)),
      );

      expect(
        tester.getSize(find.byType(FitText)).height,
        equals(tester.getSize(find.text('Abc')).height),
      );
    });

    testWidgets('AC-R8 grows with the text size of the system', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 400, child: FitText('Abc', style: style)),
      );
      final normal = tester.getSize(find.text('Abc'));

      await tester.pumpApp(
        textScale: 2,
        const SizedBox(width: 400, child: FitText('Abc', style: style)),
      );

      expect(tester.getSize(find.text('Abc')).height, normal.height * 2);
    });

    testWidgets('AC-R8 detects a text drawn under 12 px, and under 11 px '
        'when compact', (tester) async {
      await tester.pumpApp(
        const Column(
          children: [
            Text('Nine', style: TextStyle(fontSize: 9)),
            Text('Twelve', style: TextStyle(fontSize: 12)),
            SizedBox(
              width: 40,
              child: FittedBox(
                child: Text('Shrunk to fit', style: TextStyle(fontSize: 20)),
              ),
            ),
            AppDensity(
              compact: true,
              child: Column(
                children: [
                  Text('Eleven', style: TextStyle(fontSize: 11)),
                  Text('Ten', style: TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      );

      expect(
        smallDrawnText(tester),
        equals([
          '"Nine" is drawn at 9.0 px',
          '"Shrunk to fit" is drawn at 3.1 px',
          '"Ten" is drawn at 10.0 px',
        ]),
      );
    });

    for (final (density, least) in [('regular', 12), ('compact', 11)]) {
      testWidgets('AC-R8 never shrinks a text under $least px in a $density '
          'pane: what does not fit at that size wraps instead', (tester) async {
        await tester.pumpApp(
          AppDensity(
            compact: density == 'compact',
            child: const SizedBox(
              width: 60,
              child: FitText('A very long display name', style: style),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(smallDrawnText(tester), isEmpty);
        expect(tester.getSize(find.byType(FitText)).width, equals(60));
        expect(find.text('A very long display name'), findsOneWidget);
      });
    }

    testWidgets('AC-R8 never shrinks a text that is already at the least '
        'size', (tester) async {
      await tester.pumpApp(
        const SizedBox(
          width: 30,
          child: FitText(
            'A long caption',
            style: TextStyle(fontSize: AppTextStyles.minimumSize),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(smallDrawnText(tester), isEmpty);
    });
  });
}
