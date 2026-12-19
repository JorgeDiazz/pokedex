import 'dart:async';
import 'dart:convert';

import 'package:alchemist/alchemist.dart';
import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/gallery_preview.dart';
import 'package:app_ui/src/previews/stats_preview.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Which of the two sets of golden images a file of tests draws.
enum GoldenVariant {
  /// The versioned set: text as blocks, laid out with the test font, so the
  /// images do not depend on a font file (G-T3).
  ci,

  /// The set to look at, with the fonts of the design. It is only written
  /// when updating the goldens and it is not versioned.
  platform,
}

/// Declares one golden test per family of the gallery, in both themes.
///
/// The two variants live in two files because fonts are loaded for a whole
/// file of tests: the versioned images must never see the fonts of the
/// design, and the ones to look at are useless without them.
void galleryGoldens(GoldenVariant variant) {
  final platform = variant == GoldenVariant.platform;
  if (platform && !autoUpdateGoldenFiles) return;
  if (platform) setUpAll(loadPackagedFonts);
  AlchemistConfig.runWithConfig(
    config: AlchemistConfig.current().merge(
      AlchemistConfig(
        ciGoldensConfig: CiGoldensConfig(enabled: !platform),
        platformGoldensConfig: PlatformGoldensConfig(enabled: platform),
      ),
    ),
    run: () {
      for (final MapEntry(key: family, value: previews) in gallery.entries) {
        unawaited(
          goldenTest(
            'AC-E7 the previews of $family look the same in both themes',
            fileName: family,
            // A loader never settles: it is drawn at a fixed instant, after
            // the wait of the placeholders.
            pumpBeforeTest: family == 'loading'
                ? pumpNTimes(2, AppMotion.hold)
                : onlyPumpAndSettle,
            builder: () => _Sheet(previews),
          ),
        );
      }
      for (final (theme, data) in _themes) {
        unawaited(
          goldenTest(
            'AC-D6 the radar writes the value of its rings on the chart '
            'while its explanation is open, in the $theme theme',
            fileName: 'radar_scale_$theme',
            pumpBeforeTest: (tester) async {
              await tester.tap(find.byType(InfoTip));
              await tester.pumpAndSettle();
            },
            // Room over the radar, so that the explanation opens upward.
            builder: () => Padding(
              padding: const EdgeInsets.only(top: 160),
              child: Theme(data: data, child: const _AtRest(statRadarPreview)),
            ),
          ),
        );
      }
    },
  );
}

const _themeNames = ['light', 'dark'];

List<(String, ThemeData)> get _themes => [
  (_themeNames.first, AppTheme.light),
  (_themeNames.last, AppTheme.dark),
];

/// Loads the fonts that the `pubspec.yaml` of this package declares under
/// the names that its text styles use.
///
/// An app that depends on the package finds them as
/// `packages/app_ui/<family>`. The tests of the package itself get them
/// without that prefix, so each family is registered again with it.
Future<void> loadPackagedFonts() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    if (family.startsWith('packages/') || family == 'MaterialIcons') continue;
    final loader = FontLoader('packages/app_ui/$family');
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Every preview of a family, the light theme next to the dark one.
///
/// A table would ask the previews for their intrinsic size, which a
/// component that lays itself out to its width cannot give.
class _Sheet extends StatelessWidget {
  const new(this._previews);

  final Map<String, Widget Function()> _previews;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final MapEntry(key: name, value: preview) in _previews.entries)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (theme, data) in _themes)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s8),
                child: GoldenTestScenario(
                  name: '$name · $theme',
                  child: Theme(data: data, child: _AtRest(preview)),
                ),
              ),
          ],
        ),
    ],
  );
}

/// Draws a preview at rest: the system asks for less motion (G-T8).
class _AtRest extends StatelessWidget {
  const new(this._preview);

  final Widget Function() _preview;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: _preview(),
  );
}
