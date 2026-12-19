import 'package:app_ui/src/tokens/app_density.dart';
import 'package:material_ui/material_ui.dart';

/// The font families of the design and what replaces them where their files
/// are missing.
///
/// The files are declared in the `pubspec.yaml` of this package, so the
/// families carry its prefix. They travel with the app: nothing downloads a
/// font at run time (decision 0004).
abstract final class AppFonts {
  /// Names and numbers: Big Shoulders Display, at weights 800 and 900.
  static const display = 'packages/app_ui/Big Shoulders Display';

  /// Text: Recursive, at weights 400 to 700.
  static const body = 'packages/app_ui/Recursive';

  /// Figures that line up: Recursive with its monospace axis at 1.
  static const mono = 'packages/app_ui/Recursive Mono';

  /// Condensed families that stand in for [display].
  static const displayFallback = [
    'DIN Condensed',
    'Roboto Condensed',
    'Arial Narrow',
    'sans-serif-condensed',
    'Impact',
  ];

  /// Families that stand in for [body].
  static const bodyFallback = ['Roboto', 'Helvetica Neue', 'Arial'];

  /// Monospaced families that stand in for [mono].
  static const monoFallback = ['Roboto Mono', 'Menlo', 'Consolas', 'monospace'];
}

/// The type scale of the design: one style per role, without color.
///
/// There are two scales. [regular] never goes under 12 px. [compact] is for
/// a pane with little height, like a phone on its side, and never goes under
/// 11 px (AC-R8). Components read the one of their context with [of].
@immutable
class AppTextStyles {
  const new _({
    required this.mastTitle,
    required this.heroName,
    required this.rowName,
    required this.stateTitle,
    required this.barTitle,
    required this.chip,
    required this.button,
    required this.buttonSmall,
    required this.listEnd,
    required this.totalLabel,
    required this.totalValue,
    required this.tipTitle,
    required this.metricValue,
    required this.radarValue,
    required this.glyph,
    required this.numeral,
    required this.body,
    required this.statLabel,
    required this.ability,
    required this.metricUnit,
    required this.axisLabel,
    required this.tip,
    required this.hint,
    required this.notice,
    required this.label,
    required this.caption,
    required this.segment,
    required this.tag,
    required this.rowNumber,
    required this.heroNumber,
    required this.statValue,
    required this.captionMono,
    required this.keyCap,
    required this.tipValue,
    required this.tick,
  });

  /// The scale of a pane with room.
  static final regular = AppTextStyles._(
    mastTitle: _display(76, height: 0.8, tracking: -0.005),
    heroName: _display(64, height: 0.9, tracking: 0.005),
    rowName: _display(30, tracking: 0.01),
    stateTitle: _display(56, height: 0.95),
    barTitle: _display(24),
    chip: _display(24, tracking: 0.04),
    button: _display(20, tracking: 0.05),
    buttonSmall: _display(17, tracking: 0.05),
    listEnd: _display(22, tracking: 0.02),
    totalLabel: _display(26, tracking: 0.03),
    totalValue: _display(72, height: 0.8, weight: 900, tabular: true),
    tipTitle: _display(16, tracking: 0.04),
    metricValue: _display(60, height: 0.82, tracking: -0.005),
    radarValue: _display(40, height: 0.8, tabular: true),
    glyph: _display(34),
    numeral: _display(240, height: 0.78, weight: 900, tracking: -0.02),
    body: _body(16, height: 1.4),
    statLabel: _body(14, height: 1.4),
    ability: _body(17, height: 1.4, weight: 600),
    metricUnit: _body(17, weight: 600),
    axisLabel: _body(13, height: 1.15, weight: 500),
    tip: _body(13, height: 1.35, weight: 500),
    hint: _body(13, height: 1.4),
    notice: _body(13, height: 1.3, weight: 600),
    label: _body(13, weight: 600, tracking: 0.14),
    caption: _body(12, height: 1.4, weight: 600, tracking: 0.08),
    segment: _body(14, weight: 700, tracking: 0.08),
    tag: _body(12, weight: 600, tracking: 0.1),
    rowNumber: _mono(13, tracking: 0.03),
    heroNumber: _mono(14, height: 1.4, tracking: 0.05),
    statValue: _mono(14, weight: 700),
    captionMono: _mono(12, height: 1.4, tracking: 0.08),
    keyCap: _mono(12),
    tipValue: _mono(13, height: 1.35, weight: 700),
    tick: _mono(12, weight: 700, tracking: 0.02),
  );

  /// The scale of a pane with little height.
  static final compact = AppTextStyles._(
    mastTitle: _display(44, height: 0.8, tracking: -0.005),
    heroName: _display(40, height: 0.9, tracking: 0.005),
    rowName: _display(23, tracking: 0.01),
    stateTitle: _display(28, height: 0.95),
    barTitle: _display(24),
    chip: _display(16, tracking: 0.04),
    button: _display(20, tracking: 0.05),
    buttonSmall: _display(17, tracking: 0.05),
    listEnd: _display(22, tracking: 0.02),
    totalLabel: _display(17, tracking: 0.03),
    totalValue: _display(34, height: 0.8, weight: 900, tabular: true),
    tipTitle: _display(16, tracking: 0.04),
    metricValue: _display(26, height: 0.82, tracking: -0.005),
    radarValue: _display(23, height: 0.8, tabular: true),
    glyph: _display(24),
    numeral: _display(96, height: 0.78, weight: 900, tracking: -0.02),
    body: _body(14, height: 1.4),
    statLabel: _body(12, height: 1.4),
    ability: _body(13, height: 1.4, weight: 600),
    metricUnit: _body(13, weight: 600),
    axisLabel: _body(11, height: 1.15, weight: 500),
    tip: _body(13, height: 1.35, weight: 500),
    hint: _body(13, height: 1.4),
    notice: _body(12, height: 1.3, weight: 600),
    label: _body(11, weight: 600, tracking: 0.14),
    caption: _body(12, height: 1.4, weight: 600, tracking: 0.08),
    segment: _body(13, weight: 700, tracking: 0.08),
    tag: _body(11, weight: 600, tracking: 0.1),
    rowNumber: _mono(12, tracking: 0.03),
    heroNumber: _mono(12, height: 1.4, tracking: 0.05),
    statValue: _mono(12, weight: 700),
    captionMono: _mono(11, height: 1.4, tracking: 0.08),
    keyCap: _mono(12),
    tipValue: _mono(13, height: 1.35, weight: 700),
    tick: _mono(11, weight: 700, tracking: 0.02),
  );

  /// The smallest text of [regular], in logical pixels.
  static const minimumSize = 12.0;

  /// The smallest text of [compact], in logical pixels.
  static const compactMinimumSize = 11.0;

  /// The size of the title of the cover, which follows the height of its
  /// pane between these two.
  static const ({double smallest, double largest}) coverTitle = (
    smallest: 30,
    largest: 64,
  );

  /// The scale of [context]: [compact] under a compact [AppDensity].
  static AppTextStyles of(BuildContext context) =>
      AppDensity.isCompact(context) ? compact : regular;

  /// The title of the list: "Pokédex".
  final TextStyle mastTitle;

  /// The name on the poster of a detail.
  final TextStyle heroName;

  /// The name in a row of the list.
  final TextStyle rowName;

  /// The title of an error, empty, offline or not-found state, at its
  /// largest. The block shrinks it to its width.
  final TextStyle stateTitle;

  /// The title of the bar of a detail once the poster scrolls away.
  final TextStyle barTitle;

  /// The label of a type chip.
  final TextStyle chip;

  /// The label of a button.
  final TextStyle button;

  /// The label of an outlined button, the one of a list footer.
  final TextStyle buttonSmall;

  /// The mark at the end of the list.
  final TextStyle listEnd;

  /// The word "Total" under the stats.
  final TextStyle totalLabel;

  /// The sum of the stats.
  final TextStyle totalValue;

  /// The title of the explanation of the radar.
  final TextStyle tipTitle;

  /// The figure of a metric: height and weight.
  final TextStyle metricValue;

  /// The value of an axis of the radar.
  final TextStyle radarValue;

  /// The sign that stands in for an image that failed.
  final TextStyle glyph;

  /// Decorative numerals: the number behind a poster, the motif of a state
  /// and the range of the cover. Components size them to their box.
  final TextStyle numeral;

  /// Running text.
  final TextStyle body;

  /// The name of a stat next to its bar.
  final TextStyle statLabel;

  /// The name of an ability.
  final TextStyle ability;

  /// The unit after the figure of a metric.
  final TextStyle metricUnit;

  /// The name of an axis of the radar.
  final TextStyle axisLabel;

  /// The text of the explanation of the radar.
  final TextStyle tip;

  /// The hints of the cover.
  final TextStyle hint;

  /// The text of the connection notice.
  final TextStyle notice;

  /// The heading of a block of the detail, in capitals.
  final TextStyle label;

  /// Small text in capitals: the message of a list footer.
  final TextStyle caption;

  /// An option of a segmented switch.
  final TextStyle segment;

  /// The tag after a name, like the one of a hidden ability.
  final TextStyle tag;

  /// The number of a row of the list.
  final TextStyle rowNumber;

  /// The number over the name on a poster.
  final TextStyle heroNumber;

  /// The value of a stat next to its bar.
  final TextStyle statValue;

  /// Small figures in capitals: the counter of the list header.
  final TextStyle captionMono;

  /// A key of the keyboard hints.
  final TextStyle keyCap;

  /// A value in the explanation of the radar.
  final TextStyle tipValue;

  /// The value of a ring of the radar, drawn over the chart.
  final TextStyle tick;

  /// Every style of the scale, to check them all at once.
  List<TextStyle> get values => [
    mastTitle,
    heroName,
    rowName,
    stateTitle,
    barTitle,
    chip,
    button,
    buttonSmall,
    listEnd,
    totalLabel,
    totalValue,
    tipTitle,
    metricValue,
    radarValue,
    glyph,
    numeral,
    body,
    statLabel,
    ability,
    metricUnit,
    axisLabel,
    tip,
    hint,
    notice,
    label,
    caption,
    segment,
    tag,
    rowNumber,
    heroNumber,
    statValue,
    captionMono,
    keyCap,
    tipValue,
    tick,
  ];

  /// The Material text theme: the slots that the roles of the design fill.
  TextTheme get textTheme => TextTheme(
    displayLarge: mastTitle,
    displayMedium: heroName,
    displaySmall: stateTitle,
    headlineLarge: metricValue,
    headlineMedium: rowName,
    headlineSmall: barTitle,
    titleLarge: totalLabel,
    titleMedium: button,
    titleSmall: ability,
    bodyLarge: body,
    bodyMedium: statLabel,
    bodySmall: tip,
    labelLarge: segment,
    labelMedium: label,
    labelSmall: caption,
  );

  static TextStyle _display(
    double size, {
    double height = 1,
    int weight = 800,
    double tracking = 0,
    bool tabular = false,
  }) => _style(
    AppFonts.display,
    AppFonts.displayFallback,
    size,
    height: height,
    weight: weight,
    tracking: tracking,
    tabular: tabular,
  );

  static TextStyle _body(
    double size, {
    double height = 1,
    int weight = 400,
    double tracking = 0,
  }) => _style(
    AppFonts.body,
    AppFonts.bodyFallback,
    size,
    height: height,
    weight: weight,
    tracking: tracking,
  );

  static TextStyle _mono(
    double size, {
    double height = 1,
    int weight = 600,
    double tracking = 0,
  }) => _style(
    AppFonts.mono,
    AppFonts.monoFallback,
    size,
    height: height,
    weight: weight,
    tracking: tracking,
    tabular: true,
    mono: true,
  );

  /// [tracking] is in em, as the design gives it.
  ///
  /// The weight goes twice, as the weight of a static file and as the axis
  /// of a variable one, so both kinds of font file give the same result.
  static TextStyle _style(
    String family,
    List<String> fallback,
    double size, {
    required double height,
    required int weight,
    required double tracking,
    bool tabular = false,
    bool mono = false,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    height: height,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    letterSpacing: tracking * size,
    leadingDistribution: TextLeadingDistribution.even,
    fontVariations: [
      FontVariation.weight(weight.toDouble()),
      if (mono) const FontVariation('MONO', 1),
    ],
    fontFeatures: [if (tabular) const FontFeature.tabularFigures()],
  );
}
