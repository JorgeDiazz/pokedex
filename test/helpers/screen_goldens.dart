import 'package:alchemist/alchemist.dart';
import 'package:app_ui/app_ui.dart';
import 'package:app_ui/previews.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/preview_localizations.dart';

import 'screen_checks.dart';

/// Which of the two sets of golden images a file of tests draws.
enum GoldenVariant {
  /// The versioned set: text as blocks, laid out with the test font, so the
  /// images do not depend on a font file (G-T3).
  ci,

  /// The set to look at, with the fonts of the design. It is only written
  /// when updating the goldens and it is not versioned.
  platform,
}

/// Both themes of the app, by name.
final List<(String, ThemeData)> goldenThemes = [
  ('light', AppTheme.light),
  ('dark', AppTheme.dark),
];

/// Declares with [declare] the golden tests of a file in [variant] (G-T3).
///
/// The two variants live in two files because fonts are loaded for a whole
/// file of tests: the versioned images must never see the fonts of the
/// design, and the ones to look at are useless without them.
void screenGoldens(GoldenVariant variant, void Function() declare) {
  final platform = variant == GoldenVariant.platform;
  if (platform && !autoUpdateGoldenFiles) return;
  if (platform) setUpAll(loadAppFonts);
  AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      ciGoldensConfig: CiGoldensConfig(enabled: !platform),
      platformGoldensConfig: PlatformGoldensConfig(enabled: platform),
    ),
    run: declare,
  );
}

/// The name of the file of the sheet of [screen] on a screen of [size], in
/// [theme]: `pokedex_view_390x844_light`.
String goldenFile(String screen, Size size, String theme) =>
    '${screen}_${size.width.toInt()}x${size.height.toInt()}_$theme';

/// One sheet: every screen of [states], each [size] and in [theme], in rows
/// that stay about as wide as two wide screens.
Widget goldenSheet(
  Map<String, Widget Function()> states, {
  required Size size,
  required ThemeData theme,
}) {
  final columns = (_sheetWidth / size.width).floor();
  final scenarios = [
    for (final MapEntry(key: name, value: screen) in states.entries)
      GoldenTestScenario(
        name: name,
        child: SizedBox.fromSize(
          size: size,
          child: _GoldenApp(size: size, theme: theme, child: screen),
        ),
      ),
  ];
  return _Sheet(
    children: [
      for (var start = 0; start < scenarios.length; start += columns)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: scenarios.skip(start).take(columns).toList(),
        ),
    ],
  );
}

/// The screen called [name] in the sheet on screen.
Finder goldenScreen(String name) => find.byWidgetPredicate(
  (widget) => widget is GoldenTestScenario && widget.name == name,
);

const _sheetWidth = 2600.0;

/// Puts every screen of a sheet at rest, with its images.
///
/// The previews draw their sprites as the bytes of a PNG, and the engine
/// does that on the real clock, which the fake clock of a test does not
/// wait for. So the test waits on the real clock for one more sprite drawn
/// the same way: the engine does its work in order, so by then the ones
/// that the screens asked for before it are drawn too. Without that wait
/// no image arrives. Then the images are decoded, also on the real clock.
/// A loader never settles, so the screens are drawn at a fixed instant,
/// past every wait of a placeholder (G-T8).
Future<void> settleScreens(WidgetTester tester) async {
  // Until it is drawn, the window of the test is smaller than the sheet,
  // and a pointer only reaches what is inside it.
  final corner = tester.getBottomRight(find.byType(_Sheet));
  tester.view.physicalSize = Size(corner.dx, corner.dy);
  await tester.pump();
  await tester.runAsync(() => previewSpriteBytes(AppType.normal));
  await tester.pump();
  await tester.runAsync(
    () => Future.wait([
      for (final element in find.byType(Image).evaluate())
        precacheImage((element.widget as Image).image, element),
    ]),
  );
  await tester.pump(AppMotion.hold);
  await tester.pump(AppMotion.longest);
}

/// The rows of a sheet.
class _Sheet extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: children,
  );
}

/// A screen under its own app, as the app and the Widget Previewer show it:
/// on a device of [size], in Spanish, in [theme] and with the system asking
/// for less motion (G-T8).
class _GoldenApp extends StatelessWidget {
  const new({required this.size, required this.theme, required this.child});

  /// The screen of the device it stands for, which is what a layout reads.
  final Size size;
  final ThemeData theme;
  final Widget Function() child;

  @override
  Widget build(BuildContext context) {
    final localizations = previewLocalizations();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: localizations.locale,
      localizationsDelegates: localizations.localizationsDelegates,
      supportedLocales: localizations.supportedLocales,
      // As in the app, a transparent Material gives the text of every
      // screen its style.
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(size: size, disableAnimations: true),
        child: Material(
          type: MaterialType.transparency,
          child: page ?? const SizedBox.shrink(),
        ),
      ),
      home: child(),
    );
  }
}
