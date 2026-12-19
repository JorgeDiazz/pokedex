import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(ProgressRule, () {
    testWidgets('is a rule of 4 px across the width', (tester) async {
      await tester.pumpApp(const SizedBox(width: 200, child: ProgressRule()));

      expect(tester.getSize(find.byType(ProgressRule)), const Size(200, 4));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-L8 sweeps while busy', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 200, child: ProgressRule(busy: true)),
        reducedMotion: false,
      );

      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('AC-M4 keeps sweeping under reduced motion, because it is a '
        'loader', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 200, child: ProgressRule(busy: true)),
      );
      await tester.pump(AppMotion.standard.pulse * 2);

      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('stops when it is no longer busy', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 200, child: ProgressRule(busy: true)),
      );

      await tester.pumpApp(const SizedBox(width: 200, child: ProgressRule()));

      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('starts when it becomes busy, also as the faint rule of a '
        'footer', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 200, child: ProgressRule(faint: true)),
      );

      await tester.pumpApp(
        const SizedBox(
          width: 200,
          child: ProgressRule(busy: true, faint: true),
        ),
      );
      await tester.pump(AppMotion.standard.pulse ~/ 2);

      expect(tester.hasRunningAnimations, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
