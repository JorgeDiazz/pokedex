import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(ConnectionNotice, () {
    const message = 'No connection · showing saved data';

    Widget subject({required bool visible, String text = message}) => SizedBox(
      width: 390,
      child: ConnectionNotice(visible: visible, message: text),
    );

    double height(WidgetTester tester) =>
        tester.getSize(find.byType(ConnectionNotice)).height;

    testWidgets('takes no room while it is hidden', (tester) async {
      await tester.pumpApp(subject(visible: false));

      expect(height(tester), isZero);
      expect(find.text(message), findsNothing);
    });

    testWidgets('AC-O1 shows its message with an icon while visible', (
      tester,
    ) async {
      await tester.pumpApp(subject(visible: true));

      expect(find.text(message), findsOneWidget);
      expect(
        tester.widget<AppIcon>(find.byType(AppIcon)).icon,
        equals(AppIcons.offline),
      );
      expect(height(tester), greaterThan(30));
    });

    testWidgets('AC-N5 draws the icon it is given, for a notice that is '
        'not about the connection', (tester) async {
      await tester.pumpApp(
        const SizedBox(
          width: 390,
          child: ConnectionNotice(
            visible: true,
            message: message,
            icon: AppIcons.unsaved,
          ),
        ),
      );

      expect(
        tester.widget<AppIcon>(find.byType(AppIcon)).icon,
        equals(AppIcons.unsaved),
      );
    });

    testWidgets('AC-R9 tells screen readers its message when it appears and '
        'when it changes', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject(visible: true));

      expect(
        tester.getSemantics(find.byType(ConnectionNotice)),
        isSemantics(label: message, isLiveRegion: true),
      );

      await tester.pumpApp(subject(visible: true, text: 'Back online'));

      expect(
        tester.getSemantics(find.byType(ConnectionNotice)),
        isSemantics(label: 'Back online', isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('AC-M4 comes in pushing the content, in 250 ms, and goes '
        'out shrinking, in 150 ms', (tester) async {
      await tester.pumpApp(subject(visible: false), reducedMotion: false);

      await tester.pumpApp(subject(visible: true), reducedMotion: false);
      await tester.pump(AppMotion.standard.base ~/ 2);
      final comingIn = height(tester);
      await tester.pump(AppMotion.standard.base ~/ 2);
      final full = height(tester);

      expect(comingIn, inExclusiveRange(0, full));
      expect(await tester.comesToRest(), isTrue);

      await tester.pumpApp(subject(visible: false), reducedMotion: false);
      await tester.pump(AppMotion.standard.quick ~/ 2);
      final goingOut = height(tester);
      await tester.pump(AppMotion.standard.quick ~/ 2);

      expect(goingOut, inExclusiveRange(0, full));
      expect(height(tester), isZero);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 under reduced motion it fades without changing '
        'size', (tester) async {
      await tester.pumpApp(subject(visible: false));

      await tester.pumpApp(subject(visible: true));
      await tester.pump(AppMotion.lessMotion.base ~/ 2);
      final comingIn = height(tester);
      await tester.pump(AppMotion.lessMotion.base ~/ 2);

      expect(find.byType(SizeTransition), findsNothing);
      expect(comingIn, equals(height(tester)));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-R8 wraps a long message at 200 % without overflow', (
      tester,
    ) async {
      await tester.pumpApp(
        textScale: 2,
        AppDensity(compact: true, child: subject(visible: true)),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
