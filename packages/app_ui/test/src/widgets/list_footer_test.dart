import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(FooterNote, () {
    Widget subject({double width = 390, bool action = true}) => SizedBox(
      width: width,
      child: FooterNote(
        message: 'It needs a connection to load more.',
        action: action
            ? AppButton(
                label: 'Retry',
                variant: AppButtonVariant.outlined,
                onPressed: () {},
              )
            : null,
      ),
    );

    testWidgets('AC-L10 shows its message in capitals', (tester) async {
      await tester.pumpApp(subject(action: false));

      expect(find.text('IT NEEDS A CONNECTION TO LOAD MORE.'), findsOneWidget);
    });

    testWidgets('AC-R9 tells screen readers its message when it appears', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(
        tester.getSemantics(find.byType(Text).first),
        isSemantics(
          label: 'IT NEEDS A CONNECTION TO LOAD MORE.',
          isLiveRegion: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('puts its action next to the message when there is room', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(
        tester.getTopLeft(find.byType(AppButton)).dx,
        greaterThan(tester.getTopRight(find.byType(Text).first).dx),
      );
    });

    testWidgets('AC-R8 puts its action under the message when there is no '
        'room, as at 200 %', (tester) async {
      await tester.pumpApp(textScale: 2, subject());

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.byType(AppButton)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byType(Text).first).dy),
      );
    });
  });

  group(ListEnd, () {
    testWidgets('AC-L11 says that the list ended, with its count', (
      tester,
    ) async {
      await tester.pumpApp(
        const SizedBox(
          width: 390,
          child: ListEnd(label: 'The end', count: '1351'),
        ),
      );

      expect(find.text('THE END'), findsOneWidget);
      expect(find.text('1351'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('1351')).dx,
        greaterThan(tester.getTopRight(find.text('THE END')).dx),
      );
    });

    testWidgets('AC-R8 does not overflow at 200 % in a narrow pane', (
      tester,
    ) async {
      await tester.pumpApp(
        textScale: 2,
        const SizedBox(
          width: 240,
          child: ListEnd(label: 'End of the list', count: '1351'),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
