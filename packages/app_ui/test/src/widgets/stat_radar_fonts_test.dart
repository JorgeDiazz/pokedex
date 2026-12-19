import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/gallery_goldens.dart';
import '../../helpers/pump_app.dart';

/// The radar with the fonts of the design: where its labels go depends on
/// how wide and tall they are, and the square letters of the font of the
/// tests are much wider. Fonts are loaded for a whole file, so these live
/// apart.
void main() {
  setUpAll(loadPackagedFonts);

  group(StatRadar, () {
    const names = ['HP', 'Attack', 'Defense', 'Speed', 'Sp. Def', 'Sp. Atk'];

    Widget subject({required bool compact, required double width}) =>
        AppDensity(
          compact: compact,
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.only(top: 200),
              child: StatRadar(
                axes: [
                  for (final (index, value) in const [
                    255,
                    84,
                    78,
                    100,
                    85,
                    160,
                  ].indexed)
                    RadarAxis(
                      label: names[index],
                      value: value,
                      semanticLabel: '${names[index]}, $value',
                    ),
                ],
                primary: AppTypePalette.light[AppType.fire],
                infoLabel: 'How to read the radar',
                scaleTitle: 'Scale of the radar',
                ringLabels: const ['inner line', 'middle line', 'edge'],
                overScaleNote: 'supera 150',
              ),
            ),
          ),
        );

    Finder texts() => find.descendant(
      of: find.byType(StatRadar),
      matching: find.byType(RichText),
    );

    for (final (compact, width, scale) in [
      (false, 350.0, 1.0),
      (false, 350.0, 2.0),
      (false, 600.0, 2.0),
      (true, 350.0, 1.0),
      (true, 350.0, 2.0),
    ]) {
      final where =
          '${compact ? 'compact, ' : ''}${width.round()} wide with the text '
          'at ${(scale * 100).round()} %';

      testWidgets('AC-R8 no value nor name of an axis overlaps another, '
          '$where', (tester) async {
        await tester.pumpApp(
          subject(compact: compact, width: width),
          textScale: scale,
        );

        expect(tester.takeException(), isNull);
        expect(overlappingTexts(texts()), isEmpty);
      });

      testWidgets('AC-R8 its info button at 48 overlaps no value nor name of '
          'an axis, $where', (tester) async {
        await tester.pumpApp(
          subject(compact: compact, width: width),
          textScale: scale,
        );

        expect(
          textsUnder(tester, find.byType(InfoTip), texts()).where(
            (line) => !line.startsWith('i:') && !line.startsWith('SUPERA'),
          ),
          isEmpty,
        );
      });
    }
  });
}
