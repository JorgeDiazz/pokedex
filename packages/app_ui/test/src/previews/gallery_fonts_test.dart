import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/gallery_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/controls.dart';
import '../../helpers/gallery_goldens.dart';
import '../../helpers/pump_app.dart';

/// The previews with a loader in them, which never come to rest.
const _looping = 'loading';

/// Every preview, drawn with the fonts of the design.
///
/// The other tests draw with the font of the tests, whose square letters
/// are much wider than the condensed faces of the design: a text that
/// shrinks to its width shrinks there far more than a person ever sees.
/// Fonts are loaded for a whole file of tests, so these live apart.
void main() {
  setUpAll(loadPackagedFonts);

  group('gallery with the fonts of the design', () {
    for (final MapEntry(key: family, value: entries) in gallery.entries) {
      for (final MapEntry(key: name, value: preview) in entries.entries) {
        for (final scale in [1, 2]) {
          testWidgets('AC-R8 $family/$name with the text at ${scale * 100} % '
              'does not overflow, draws no text under 12 px, nor under 11 px '
              'when compact, and no control under 48', (tester) async {
            await tester.binding.setSurfaceSize(const Size(1000, 4800));
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpApp(preview(), textScale: scale.toDouble());
            await tester.pump(AppMotion.hold);
            if (family != _looping) await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.byType(RichText), findsWidgets);
            expect(smallDrawnText(tester), isEmpty);
            expect(undersizedControls(tester), isEmpty);
          });
        }
      }
    }
  });
}
