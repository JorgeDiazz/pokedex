/// The proportions of a detail in a pane wider than tall, where the poster
/// takes the side and the data the rest, and of the motion that the scroll
/// drives (decision 0009).
///
/// They are shares of the pane, not measures: they follow its size.
abstract final class AppLayout {
  /// The share of the width that the poster takes.
  static const double posterShare = 0.45;

  /// The share of the width that the poster takes in a compact pane.
  static const double posterShareCompact = 0.42;

  /// The room before the data, as a share of the width: the artwork hangs
  /// over it from the poster.
  static const double dataStart = 0.1;

  /// The room after the data, as a share of the width.
  static const double dataEnd = 0.045;

  /// The room over and under the data, as a share of the height.
  static const double dataVertical = 0.04;

  /// The widest the data gets, in logical pixels.
  static const double dataMaxWidth = 600;

  /// The width of the radar next to the poster, as a share of the height.
  static const double radarShare = 0.27;

  /// The width of the radar next to the poster in a compact pane, as a
  /// share of the height.
  static const double radarShareCompact = 0.45;

  /// How fast the giant number moves against the scroll of the detail.
  static const double parallax = 0.5;

  /// The share of the width that the list takes next to a detail, between
  /// `AppSizes.listPaneMin` and `AppSizes.listPaneMax`.
  static const double listShare = 0.3;
}
