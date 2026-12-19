import 'package:app_ui/src/tokens/app_density.dart';
import 'package:flutter/widgets.dart';

/// The sizes that do not change with the density: touch, lines, focus and
/// the largest images.
abstract final class AppSizes {
  /// The least width and height of anything that can be pressed, which is
  /// also the least size it is seen at (AC-R8, G-U10): the icon button and
  /// the info button draw a circle of this size.
  static const double touchTarget = 48;

  /// The box of an icon.
  static const double icon = 24;

  /// A hairline: the line between rows.
  static const double hairline = 1;

  /// The outline of a control or a tag.
  static const double outline = 1.5;

  /// A stroke: icons and the outline of a button.
  static const double stroke = 2;

  /// A thick rule: under the list header, over the total, the spine of a
  /// marked row.
  static const double rule = 4;

  /// The width of the focus ring.
  static const double focusRing = 3;

  /// The gap between a control and its focus ring.
  static const double focusGap = 2;

  /// The height of the bar of a detail.
  static const double bar = 56;

  /// The longest line of running text, in characters.
  static const double measure = 36;

  /// The widest that the silhouette behind a state gets.
  static const double backdrop = 420;

  /// The widest that the image of a row previewed on the cover gets.
  static const double coverSprite = 384;

  /// The narrowest that the list gets next to a detail.
  static const double listPaneMin = 320;

  /// The widest that the list gets next to a detail.
  static const double listPaneMax = 400;

  /// The room at the side of the list where its scrollbar lives, where
  /// there is a pointer: the bar never covers a row or a button.
  static const double scrollbarGutter = 12;
}

/// The sizes of the components, which shrink in a pane with little height.
enum AppMetrics {
  /// The sizes of a pane with room.
  regular(
    rowHeight: 88,
    sprite: 96,
    rowMark: 28,
    chipHeight: 38,
    chipPadding: 14,
    statHeight: 34,
    statTrack: 14,
    statGap: 12,
    segmentMinWidth: 96,
    segmentPadding: 18,
    radarGutter: 76,
    radarAxisGap: 12,
    noticePadding: 9,
    labelGap: 10,
    totalRule: 4,
    totalPadding: 12,
    stateHeight: 340,
    stateMotifGap: 26,
    stateActionGap: 26,
    skeletonSprite: 52,
    skeletonNumber: 44,
    skeletonGap: 8,
    skeletonName: 24,
    skeletonChip: 104,
    skeletonMetric: Size(110, 50),
    radarNameGap: 7,
    radarFigureGap: 3,
  ),

  /// The sizes of a pane with little height.
  compact(
    rowHeight: 56,
    sprite: 64,
    rowMark: 24,
    chipHeight: 24,
    chipPadding: 9,
    statHeight: 20,
    statTrack: 9,
    statGap: 8,
    segmentMinWidth: 88,
    segmentPadding: 14,
    radarGutter: 46,
    radarAxisGap: 8,
    noticePadding: 5,
    labelGap: 5,
    totalRule: 3,
    totalPadding: 5,
    stateHeight: 250,
    stateMotifGap: 10,
    stateActionGap: 12,
    skeletonSprite: 36,
    skeletonNumber: 44,
    skeletonGap: 5,
    skeletonName: 16,
    skeletonChip: 72,
    skeletonMetric: Size(110, 26),
    radarNameGap: 6,
    radarFigureGap: 1,
  );

  new({
    required this.rowHeight,
    required this.sprite,
    required this.rowMark,
    required this.chipHeight,
    required this.chipPadding,
    required this.statHeight,
    required this.statTrack,
    required this.statGap,
    required this.segmentMinWidth,
    required this.segmentPadding,
    required this.radarGutter,
    required this.radarAxisGap,
    required this.noticePadding,
    required this.labelGap,
    required this.totalRule,
    required this.totalPadding,
    required this.stateHeight,
    required this.stateMotifGap,
    required this.stateActionGap,
    required this.skeletonSprite,
    required this.skeletonNumber,
    required this.skeletonGap,
    required this.skeletonName,
    required this.skeletonChip,
    required this.skeletonMetric,
    required this.radarNameGap,
    required this.radarFigureGap,
  });

  /// The sizes of [context]: [compact] under a compact [AppDensity].
  static AppMetrics of(BuildContext context) =>
      AppDensity.isCompact(context) ? compact : regular;

  /// The least height of a row of the list.
  final double rowHeight;

  /// The side of the sprite of a row, which overhangs the line under it.
  final double sprite;

  /// The width of the column of the mark at the end of a row.
  final double rowMark;

  /// The least height of a type chip.
  final double chipHeight;

  /// The side padding of a type chip.
  final double chipPadding;

  /// The least height of the row of a stat.
  final double statHeight;

  /// The height of the track of a stat bar.
  final double statTrack;

  /// The gap between the label, the value and the bar of a stat.
  final double statGap;

  /// The least width of an option of a segmented switch.
  final double segmentMinWidth;

  /// The side padding of an option of a segmented switch.
  final double segmentPadding;

  /// The room that the radar leaves at each side for the values of its
  /// axes.
  final double radarGutter;

  /// The gap between the radar and the value of an axis.
  final double radarAxisGap;

  /// The vertical padding of the connection notice.
  final double noticePadding;

  /// The gap under the heading of a block.
  final double labelGap;

  /// The thickness of the rule over the total of the stats.
  final double totalRule;

  /// The gap between the rule over the total of the stats and the total.
  final double totalPadding;

  /// The least height of the block of a state.
  final double stateHeight;

  /// The gap under the motif of a state.
  final double stateMotifGap;

  /// The gap over the action of a state.
  final double stateActionGap;

  /// The side of the placeholder of the sprite of a row that loads.
  final double skeletonSprite;

  /// The width of the placeholder of the number of a row that loads.
  final double skeletonNumber;

  /// The gap between the placeholders of the number and the name of a row.
  final double skeletonGap;

  /// The height of the placeholder of the name of a row that loads.
  final double skeletonName;

  /// The width of the placeholder of a type chip.
  final double skeletonChip;

  /// The size of the placeholder of a measure, like the height.
  final Size skeletonMetric;

  /// The gap between the value of an axis of the radar and its name.
  final double radarNameGap;

  /// The gap between the value of a side axis of the radar and its name,
  /// under it.
  final double radarFigureGap;
}
