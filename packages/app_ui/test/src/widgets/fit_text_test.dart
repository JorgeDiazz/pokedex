import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  });
}
