import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

enum _View { bars, radar }

void main() {
  group(SegmentedSwitch, () {
    late List<_View> changes;

    setUp(() => changes = []);

    Widget subject({
      _View selected = _View.bars,
      bool expand = false,
      double width = 350,
    }) => SizedBox(
      width: width,
      child: Align(
        alignment: Alignment.centerLeft,
        child: SegmentedSwitch<_View>(
          options: const {_View.bars: 'Bars', _View.radar: 'Radar'},
          selected: selected,
          semanticLabel: 'View of the stats',
          expand: expand,
          onChanged: changes.add,
        ),
      ),
    );

    testWidgets('AC-D6 a press on the other option asks to change to it', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      await tester.tap(find.text('RADAR'));

      expect(changes, equals([_View.radar]));
    });

    for (final theme in testThemes) {
      testWidgets('AC-D6 shows the option it is given as the chosen one,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(), theme: theme.data);
        final before = tester.widget<Text>(find.text('RADAR')).style?.color;

        await tester.pumpApp(subject(selected: _View.radar), theme: theme.data);

        expect(before, equals(theme.colors.ink));
        expect(
          tester.widget<Text>(find.text('RADAR')).style?.color,
          equals(theme.colors.paper),
        );
        expect(
          tester.widget<Text>(find.text('BARS')).style?.color,
          equals(theme.colors.ink),
        );
      });
    }

    testWidgets('a press on the chosen option changes nothing', (tester) async {
      await tester.pumpApp(subject());

      await tester.tap(find.text('BARS'));

      expect(changes, isEmpty);
    });

    testWidgets('AC-R5 Enter on the focused option chooses it', (tester) async {
      await tester.pumpApp(subject());

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);

      expect(changes, equals([_View.radar]));
    });

    testWidgets('AC-R8 every option is 48 tall and is drawn that tall', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(tester.getSize(find.byType(SegmentedSwitch<_View>)).height, 48);
      expect(undersizedControls(tester), isEmpty);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('G-U10 on a phone it takes the whole width and splits it '
        'evenly among its options', (tester) async {
      await tester.pumpApp(subject(expand: true));

      final options = find.byType(Pressable);

      expect(tester.getSize(find.byType(SegmentedSwitch<_View>)).width, 350);
      expect(tester.getSize(options.first).width, equals(175));
      expect(tester.getSize(options.last).width, equals(175));
    });

    testWidgets('on its own it is as wide as its options, each at least '
        '96', (tester) async {
      await tester.pumpApp(subject());

      final options = find.byType(Pressable);

      expect(
        tester.getSize(find.byType(SegmentedSwitch<_View>)).width,
        lessThan(350),
      );
      expect(tester.getSize(options.first).width, greaterThanOrEqualTo(96));
      expect(tester.getSize(options.last).width, greaterThanOrEqualTo(96));
    });

    testWidgets('screen readers get what it chooses and which option is '
        'chosen', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject(selected: _View.radar));

      expect(find.bySemanticsLabel('View of the stats'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Radar')),
        isSemantics(
          label: 'Radar',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Bars')),
        isSemantics(isButton: true, isSelected: false, hasSelectedState: true),
      );
      handle.dispose();
    });

    testWidgets('AC-R8 at 200 % its labels shrink to their half, compact '
        'or not', (tester) async {
      for (final compact in [false, true]) {
        await tester.pumpApp(
          textScale: 2,
          AppDensity(
            compact: compact,
            child: subject(expand: true, width: 200),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(undersizedControls(tester), isEmpty);
      }
    });
  });
}
