import 'package:app_ui/app_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(EntryRow, () {
    final fire = AppTypePalette.light[AppType.fire];

    Widget subject({
      TypeColors? mark,
      TypeColors? secondMark,
      bool selected = false,
      VoidCallback? onPressed,
      ValueChanged<bool>? onHighlightChanged,
      String name = 'Charizard',
    }) => SizedBox(
      width: 390,
      child: EntryRow(
        number: '#0006',
        name: name,
        semanticLabel: 'Charizard, number 6',
        sprite: const ColoredBox(color: Color(0xFF00FF00)),
        mark: mark,
        secondMark: secondMark,
        selected: selected,
        onPressed: onPressed ?? () {},
        onHighlightChanged: onHighlightChanged,
      ),
    );

    List<AppIcons> icons(WidgetTester tester) => [
      for (final icon in tester.widgetList<AppIcon>(find.byType(AppIcon)))
        icon.icon,
    ];

    Finder spine() => find.descendant(
      of: find.byType(EntryRow),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            switch ((widget.decoration as BoxDecoration).gradient) {
              LinearGradient(:final begin) => begin == Alignment.topCenter,
              _ => false,
            },
      ),
    );

    testWidgets('AC-L2 shows the number and, under it, the name in '
        'capitals', (tester) async {
      await tester.pumpApp(subject());

      expect(find.text('#0006'), findsOneWidget);
      expect(find.text('CHARIZARD'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('#0006')).dy,
        lessThan(tester.getTopLeft(find.text('CHARIZARD')).dy),
      );
    });

    testWidgets('AC-R8 is a button that says its name and number to screen '
        'readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(
        tester.getSemantics(find.bySemanticsLabel('Charizard, number 6')),
        isSemantics(
          label: 'Charizard, number 6',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('AC-R8 is 88 tall, 56 when compact, and never under 48', (
      tester,
    ) async {
      await tester.pumpApp(subject());
      final regular = tester.getSize(find.byType(EntryRow)).height;

      await tester.pumpApp(AppDensity(compact: true, child: subject()));

      expect(regular, equals(88));
      expect(tester.getSize(find.byType(EntryRow)).height, equals(56));
      expect(undersizedControls(tester), isEmpty);
    });

    testWidgets('calls onPressed on a tap', (tester) async {
      var presses = 0;
      await tester.pumpApp(subject(onPressed: () => presses++));

      await tester.tap(find.byType(EntryRow));

      expect(presses, equals(1));
    });

    for (final theme in testThemes) {
      testWidgets('a row that is not saved has no mark,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(), theme: theme.data);

        expect(icons(tester), isEmpty);
        expect(spine(), findsNothing);
        expect(
          tester.widget<Text>(find.text('#0006')).style?.color,
          equals(theme.colors.inkSoft),
        );
      });
    }

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      final flying = theme.palette[AppType.flying];
      testWidgets('AC-L15 a saved row is marked with the color of its type '
          'and with two signs that are not color: a spine and a check,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          subject(mark: fire, secondMark: flying),
          theme: theme.data,
        );

        final gradient =
            (tester.widget<DecoratedBox>(spine()).decoration as BoxDecoration)
                    .gradient!
                as LinearGradient;

        expect(icons(tester), equals([AppIcons.saved]));
        expect(gradient.colors.first, equals(fire.accent));
        expect(gradient.colors.last, equals(flying.accent));
        expect(tester.getSize(spine()), const Size(AppSizes.rule, 88));
      });
    }

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      testWidgets('AC-U4 the number of a saved row uses the text color of '
          'its type, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(mark: fire), theme: theme.data);

        expect(
          tester.widget<Text>(find.text('#0006')).style?.color,
          equals(fire.onAccent),
        );
      });
    }

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      testWidgets('AC-R3 the selected row is a block of ink with an arrow,'
          ' in the ${theme.name} theme', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpApp(
          subject(selected: true, mark: fire),
          theme: theme.data,
        );

        final box = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(EntryRow),
            matching: find.byType(AnimatedContainer),
          ),
        );

        expect((box.decoration! as BoxDecoration).color, theme.colors.ink);
        expect(icons(tester), equals([AppIcons.forward]));
        expect(
          tester.widget<Text>(find.text('CHARIZARD')).style?.color,
          equals(theme.colors.paper),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Charizard, number 6')),
          isSemantics(isSelected: true, hasSelectedState: true),
        );
        handle.dispose();
      });
    }

    testWidgets('AC-M4 the spine draws itself in 400 ms when the row '
        'becomes saved in front of the user', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);
      double drawn() => tester
          .widget<Transform>(
            find.ancestor(of: spine(), matching: find.byType(Transform)).first,
          )
          .transform
          .entry(1, 1);

      await tester.pumpApp(subject(mark: fire), reducedMotion: false);
      final atFirst = drawn();
      await tester.pump(AppMotion.standard.emphasis);

      expect(atFirst, equals(0));
      expect(drawn(), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-L15 a row that arrives saved has its spine from the '
        'start', (tester) async {
      await tester.pumpApp(subject(mark: fire), reducedMotion: false);

      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 under reduced motion the spine of a row that '
        'becomes saved is simply there', (tester) async {
      await tester.pumpApp(subject());

      await tester.pumpApp(subject(mark: fire));

      expect(spine(), findsOneWidget);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('G-U6 uses no blur, mask, animated opacity or clip', (
      tester,
    ) async {
      await tester.pumpApp(
        subject(mark: fire, selected: true),
        reducedMotion: false,
      );

      for (final forbidden in [
        Opacity,
        FadeTransition,
        AnimatedOpacity,
        ShaderMask,
        BackdropFilter,
        ClipRect,
        ClipRRect,
        ClipPath,
      ]) {
        expect(
          find.descendant(
            of: find.byType(EntryRow),
            matching: find.byType(forbidden),
          ),
          findsNothing,
          reason: '$forbidden',
        );
      }
    });

    testWidgets('AC-R6 tells when the pointer is on it, to preview it', (
      tester,
    ) async {
      final highlights = <bool>[];
      await tester.pumpApp(subject(onHighlightChanged: highlights.add));
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(700, 500));
      await mouse.moveTo(tester.getCenter(find.byType(EntryRow)));
      await tester.pumpAndSettle();

      expect(highlights, equals([true]));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        equals(1),
        reason: 'the sprite does not grow under reduced motion',
      );
    });

    testWidgets('AC-R6 the sprite grows a little under the pointer', (
      tester,
    ) async {
      await tester.pumpApp(subject(), reducedMotion: false);
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(700, 500));
      await mouse.moveTo(tester.getCenter(find.byType(EntryRow)));
      await tester.pumpAndSettle();

      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        equals(1.06),
      );
    });

    testWidgets('AC-R8 a long name at 200 % shrinks to its width and the '
        'row grows, without overflow', (tester) async {
      await tester.pumpApp(
        textScale: 2,
        subject(name: 'Tapu Fini Extraordinarily Long', mark: fire),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(EntryRow)).height,
        greaterThanOrEqualTo(88),
      );
    });
  });
}
