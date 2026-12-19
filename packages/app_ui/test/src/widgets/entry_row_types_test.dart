import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// The mark of a saved row of one type and of two, as the prototype draws
/// it: the spine split in two halves, one per type, and the number over a
/// blend from the first color to the second.
void main() {
  group(EntryRow, () {
    List<Color> colorsOf(WidgetTester tester, Finder box) =>
        ((tester.widget<DecoratedBox>(box).decoration as BoxDecoration)
                    .gradient!
                as LinearGradient)
            .colors;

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

    Finder number() => find
        .ancestor(of: find.text('#0006'), matching: find.byType(DecoratedBox))
        .first;

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      final flying = theme.palette[AppType.flying];
      for (final (types, second, colors) in [
        ('one type', null, [fire.accent, fire.accent]),
        ('two types', flying, [fire.accent, flying.accent]),
      ]) {
        testWidgets('AC-L15 the spine and the number of a saved row of '
            '$types carry the color of each, in the ${theme.name} '
            'theme', (tester) async {
          await tester.pumpApp(
            SizedBox(
              width: 390,
              child: EntryRow(
                number: '#0006',
                name: 'Charizard',
                semanticLabel: 'Charizard, number 6, saved',
                sprite: const SizedBox.shrink(),
                mark: fire,
                secondMark: second,
                onPressed: () {},
              ),
            ),
            theme: theme.data,
          );

          expect(colorsOf(tester, number()), equals(colors));
          expect(
            colorsOf(tester, spine()),
            equals([colors.first, colors.first, colors.last, colors.last]),
          );
        });
      }
    }
  });
}
