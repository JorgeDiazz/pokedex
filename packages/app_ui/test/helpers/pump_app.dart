import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The room that [testApp] leaves around what it shows.
const testMargin = 8.0;

/// Puts [child] under the theme and the settings of a test.
///
/// By default the system asks for less motion, so every component is at
/// rest after one frame (G-T8). A test of an animation passes
/// `reducedMotion: false`.
Widget testApp(
  Widget child, {
  ThemeData? theme,
  bool reducedMotion = true,
  double textScale = 1,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: theme ?? AppTheme.light,
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reducedMotion,
      textScaler: TextScaler.linear(textScale),
    ),
    child: page ?? const SizedBox.shrink(),
  ),
  // Away from the edges: the accessibility guidelines skip what touches
  // them, as if it were scrolling out of view.
  home: Material(
    child: Padding(
      padding: const EdgeInsets.all(testMargin),
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

/// Shortcuts to pump a component of the package.
extension PumpApp on WidgetTester {
  /// Pumps [child] under [testApp].
  Future<void> pumpApp(
    Widget child, {
    ThemeData? theme,
    bool reducedMotion = true,
    double textScale = 1,
  }) => pumpWidget(
    testApp(
      child,
      theme: theme,
      reducedMotion: reducedMotion,
      textScale: textScale,
    ),
  );

  /// Whether nothing is moving any more.
  ///
  /// An animation is at its end when its time is up and stops one frame
  /// later, so this lets a moment pass first.
  Future<bool> comesToRest() async {
    await pump(const Duration(milliseconds: 1));
    return !hasRunningAnimations;
  }
}
