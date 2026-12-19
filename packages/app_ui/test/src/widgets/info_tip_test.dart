import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(InfoTip, () {
    late List<bool> openings;

    setUp(() => openings = []);

    /// The button at [top] px from the top of a screen of 800 by 600.
    Widget subject({double top = 400, double left = 20}) => SizedBox.expand(
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            child: InfoTip(
              semanticLabel: 'How to read the radar',
              title: 'Scale of the radar',
              rows: const [
                (value: '50', label: 'inner line'),
                (value: '100', label: 'middle line'),
                (value: '150', label: 'edge'),
              ],
              onOpenChanged: openings.add,
            ),
          ),
          const Positioned(
            right: 0,
            bottom: 0,
            child: SizedBox.square(
              dimension: 60,
              key: ValueKey('elsewhere'),
              child: ColoredBox(color: Color(0xFF00FF00)),
            ),
          ),
        ],
      ),
    );

    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byType(Pressable));
      await tester.pumpAndSettle();
    }

    Finder tip() => find.text('SCALE OF THE RADAR');

    testWidgets('AC-R8 its button is a square of 48', (tester) async {
      await tester.pumpApp(subject());

      expect(tester.getSize(find.byType(InfoTip)), const Size.square(48));
      expect(undersizedControls(tester), isEmpty);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('AC-R8 what the open explanation holds is measured like any '
        'other control, apart from its icon-only button', (tester) async {
      await tester.pumpApp(subject());

      await open(tester);

      expect(tip(), findsOneWidget);
      expect(undersizedControls(tester), isEmpty);
    });

    testWidgets('AC-D6 a press opens the explanation, with the value of '
        'each ring', (tester) async {
      await tester.pumpApp(subject());

      expect(tip(), findsNothing);

      await open(tester);

      expect(tip(), findsOneWidget);
      for (final text in ['50', 'inner line', '100', 'middle line', '150']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(openings, equals([true]));
    });

    testWidgets('AC-D6 the explanation opens over the button, so it does '
        'not cover what it explains', (tester) async {
      await tester.pumpApp(subject());

      await open(tester);

      expect(
        tester.getBottomLeft(tip()).dy,
        lessThan(tester.getTopLeft(find.byType(InfoTip)).dy),
      );
    });

    testWidgets('AC-D6 the explanation flips under the button when there '
        'is no room over it', (tester) async {
      await tester.pumpApp(subject(top: 100));

      await open(tester);

      expect(
        tester.getTopLeft(tip()).dy,
        greaterThan(tester.getBottomLeft(find.byType(InfoTip)).dy - 4),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the explanation stays on screen when the button is at the '
        'end of it', (tester) async {
      await tester.pumpApp(subject(left: 730));

      await open(tester);

      expect(tester.takeException(), isNull);
      expect(tester.getTopRight(find.text('middle line')).dx, lessThan(800));
    });

    testWidgets('AC-D6 a second press closes it', (tester) async {
      await tester.pumpApp(subject());
      await open(tester);

      await open(tester);

      expect(tip(), findsNothing);
      expect(openings, equals([true, false]));
    });

    testWidgets('AC-D6 a press anywhere else closes it', (tester) async {
      await tester.pumpApp(subject());
      await open(tester);

      await tester.tap(find.byKey(const ValueKey('elsewhere')));
      await tester.pumpAndSettle();

      expect(tip(), findsNothing);
      expect(openings, equals([true, false]));
    });

    testWidgets('a press on the explanation itself keeps it open', (
      tester,
    ) async {
      await tester.pumpApp(subject());
      await open(tester);

      await tester.tap(tip());
      await tester.pumpAndSettle();

      expect(tip(), findsOneWidget);
    });

    testWidgets('AC-D6 Escape closes it and keeps the focus on the button', (
      tester,
    ) async {
      await tester.pumpApp(subject());
      await open(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(tip(), findsNothing);
      expect(openings, equals([true, false]));
      expect(
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byType(Pressable),
              matching: find.byType(GestureDetector),
            ),
          ),
        ).hasPrimaryFocus,
        isTrue,
      );
    });

    testWidgets('AC-D6 Escape closes it wherever the focus is, before '
        'anyone else gets it, and brings the focus back to the button', (
      tester,
    ) async {
      var escapes = 0;
      final elsewhere = FocusNode(debugLabel: 'elsewhere');
      addTearDown(elsewhere.dispose);
      await tester.pumpApp(
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => escapes++,
          },
          child: Focus(focusNode: elsewhere, child: subject()),
        ),
      );
      await open(tester);
      elsewhere.requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(tip(), findsNothing);
      expect(openings, equals([true, false]));
      expect(escapes, isZero);
      expect(elsewhere.hasPrimaryFocus, isFalse);
      expect(
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byType(Pressable),
              matching: find.byType(GestureDetector),
            ),
          ),
        ).hasPrimaryFocus,
        isTrue,
      );
    });

    testWidgets('AC-D6 while it is closed, Escape is left for whoever is '
        'over it', (tester) async {
      var escapes = 0;
      await tester.pumpApp(
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => escapes++,
          },
          child: subject(),
        ),
      );
      await open(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      final whileOpen = escapes;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);

      expect(whileOpen, isZero);
      expect(escapes, equals(1));
    });

    testWidgets('screen readers know whether it is open, and hear the '
        'explanation when it opens', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());
      final button = find.bySemanticsLabel('How to read the radar');

      expect(
        tester.getSemantics(button),
        isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
      );

      await open(tester);

      expect(
        tester.getSemantics(button),
        isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
      );
      expect(tester.getSemantics(tip()), isSemantics(isLiveRegion: true));
      handle.dispose();
    });

    testWidgets('AC-M4 the explanation comes in with a fade of 150 ms', (
      tester,
    ) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      await tester.tap(find.byType(Pressable));
      await tester.pump();
      await tester.pump(AppMotion.standard.quick);

      expect(tip(), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-R8 at 200 % the explanation grows and stays on '
        'screen', (tester) async {
      await tester.pumpApp(textScale: 2, subject());

      await open(tester);

      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(tip()).dy, greaterThanOrEqualTo(0));
    });
  });
}
