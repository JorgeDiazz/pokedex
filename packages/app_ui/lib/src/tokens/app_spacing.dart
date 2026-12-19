/// The spacing scale, in logical pixels.
///
/// Every padding and gap of a screen comes from here (G-U4).
abstract final class AppSpacing {
  /// 2 px: the padding inside a tag.
  static const double s2 = 2;

  /// 4 px.
  static const double s4 = 4;

  /// 6 px: between a sprite and its text.
  static const double s6 = 6;

  /// 8 px: between chips.
  static const double s8 = 8;

  /// 10 px: under the heading of a block.
  static const double s10 = 10;

  /// 12 px.
  static const double s12 = 12;

  /// 16 px.
  static const double s16 = 16;

  /// 20 px.
  static const double s20 = 20;

  /// 24 px.
  static const double s24 = 24;

  /// 28 px.
  static const double s28 = 28;

  /// 32 px.
  static const double s32 = 32;

  /// 40 px.
  static const double s40 = 40;

  /// 48 px.
  static const double s48 = 48;

  /// The side margin of a screen.
  static const double gutter = s20;

  /// The side margin of a screen with little height.
  static const double gutterCompact = s16;

  /// The gap between the blocks of a detail.
  static const double block = 30;

  /// The gap between the blocks of a detail with little height.
  static const double blockCompact = s6;

  /// Above and below the number of a row, and between it and the name.
  static const double rowNumber = 3;

  /// The side padding of a key cap.
  static const double keyCap = 7;

  /// The side padding of the explanation of the radar.
  static const double tipSide = 15;

  /// The padding over the title of the explanation of the radar.
  static const double tipTop = 13;
}

/// The corner radii. The design is square: only a round mark is rounded.
abstract final class AppRadius {
  /// Square corners: every surface and every control.
  static const double none = 0;

  /// A full round: the mark of the info button.
  static const double full = 999;
}
