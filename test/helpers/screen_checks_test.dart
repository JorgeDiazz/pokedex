import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_checks.dart';

void main() {
  group('brokenWords', () {
    Future<void> pumpText(WidgetTester tester, Widget text) =>
        tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(alignment: Alignment.topLeft, child: text),
          ),
        );

    testWidgets('AC-R8 finds a word that a narrow box draws on two lines', (
      tester,
    ) async {
      await pumpText(tester, const SizedBox(width: 30, child: Text('BARRAS')));

      expect(brokenWords(tester), equals(['"BARRAS" is broken in "BARRAS"']));
    });

    testWidgets('AC-R8 takes a word in two sizes on one line for a whole '
        'word', (tester) async {
      await pumpText(
        tester,
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '90,5', style: TextStyle(fontSize: 40)),
              TextSpan(text: 'kg', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );

      expect(brokenWords(tester), isEmpty);
    });
  });
}
