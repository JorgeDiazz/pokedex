import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The row at the top of a list, and how much of it is scrolled away.
typedef _Anchor = ({int index, double fraction});

/// Keeps the first row of the list under it at the top when the measures of
/// the list change: across the breakpoint of the layout, when the device
/// turns, and when the list comes back from under a detail (AC-R4).
///
/// The rows keep their place in the list but not on the screen: the header
/// and the rows change height with the width and the density, so the same
/// offset shows another row. The anchor is taken as the user scrolls, and
/// the list jumps back to it once its new measures are known
/// (decision 0006).
class ListAnchor extends StatefulWidget {
  /// Keeps the first visible row of the list in [child].
  const new({required this.child, super.key});

  /// The list.
  final Widget child;

  @override
  State<ListAnchor> createState() => _ListAnchorState();
}

class _ListAnchorState extends State<ListAnchor> {
  _Anchor? _anchor;

  bool _onNotification(Notification notification) {
    switch (notification) {
      case ScrollUpdateNotification(depth: 0, :final context?, :final metrics):
        _anchor = _measure(context, metrics.pixels);
      case ScrollMetricsNotification(depth: 0, :final context):
        _restore(context);
    }
    return false;
  }

  /// The row at the top of the list that fired from [context] once it is
  /// scrolled to [pixels], or `null` while the top shows what comes before
  /// the rows.
  ///
  /// The rows are not laid out at [pixels] yet: where each one starts in
  /// the list is all that is read of them, and that does not change with
  /// the scroll.
  _Anchor? _measure(BuildContext context, double pixels) {
    final rows = _rowsUnder(context.findRenderObject());
    final first = rows?.firstChild;
    if (rows == null || first == null) return null;
    final offset = pixels - rows.constraints.precedingScrollExtent;
    if (offset <= 0) return null;
    final (:index, :start, :extent) = _rowAt(rows, first, offset: offset);
    return (index: index, fraction: (offset - start) / extent);
  }

  /// Takes the list that fired from [context] back to its anchor, once its
  /// rows are laid out with their new measures.
  void _restore(BuildContext context) {
    final anchor = _anchor;
    final rows = _rowsUnder(context.findRenderObject());
    final first = rows?.firstChild;
    final position = Scrollable.maybeOf(context)?.position;
    if (anchor == null || rows == null || first == null || position == null) {
      return;
    }
    final (:start, :extent, index: _) = _rowAt(
      rows,
      first,
      index: anchor.index,
    );
    final target =
        (rows.constraints.precedingScrollExtent +
                start +
                anchor.fraction * extent)
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (!nearEqual(
      target,
      position.pixels,
      Tolerance.defaultTolerance.distance,
    )) {
      position.jumpTo(target);
    }
  }

  /// Where a row of [rows] starts and how tall it is: the one at [offset]
  /// into the list, or the one at [index]. [first] is the first row that is
  /// laid out.
  ///
  /// A row that is not laid out is measured as the first one that is.
  // ponytail: every row has the same height (decision 0006), so the guess
  // only matters for the row the list is about to show.
  static ({int index, double start, double extent}) _rowAt(
    RenderSliverMultiBoxAdaptor rows,
    RenderBox first, {
    double? offset,
    int? index,
  }) {
    for (var row = rows.firstChild; row != null; row = rows.childAfter(row)) {
      final start = rows.childScrollOffset(row) ?? 0;
      final extent = row.size.height;
      final at = rows.indexOf(row);
      if (at == index ||
          (offset != null && offset >= start && offset < start + extent)) {
        return (index: at, start: start, extent: extent);
      }
    }
    final extent = first.size.height;
    final firstStart = rows.childScrollOffset(first) ?? 0;
    final at =
        index ?? rows.indexOf(first) + ((offset ?? 0) - firstStart) ~/ extent;
    return (
      index: at,
      start: firstStart + (at - rows.indexOf(first)) * extent,
      extent: extent,
    );
  }

  /// The rows of the first list found under [object].
  static RenderSliverMultiBoxAdaptor? _rowsUnder(RenderObject? object) {
    if (object == null) return null;
    if (object is RenderSliverMultiBoxAdaptor) return object;
    RenderSliverMultiBoxAdaptor? found;
    object.visitChildren((child) => found ??= _rowsUnder(child));
    return found;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<Notification>(
    onNotification: _onNotification,
    child: widget.child,
  );
}
