/// The widths and heights where the layout changes (G-U3).
abstract final class AppBreakpoints {
  /// From this width on, the list and the detail share the screen
  /// (AC-R2, AC-R3).
  static const double twoPane = 840;

  /// Up to this height, the list takes its compact sizes: a phone on its
  /// side.
  static const double compactHeight = 500;

  /// Up to this height, a detail that is wider than tall takes its compact
  /// sizes and nothing in it scrolls.
  static const double compactPaneHeight = 460;

  /// From this text scale on, a screen whose names no longer fit gives up
  /// its second pane (AC-R8).
  static const double largeText = 1.5;
}
