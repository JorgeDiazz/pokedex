import 'package:flutter/widgets.dart';

/// Tells the components under it that the pane has little height, like a
/// phone on its side, so they take their compact sizes.
///
/// The screen decides when: it compares the height of its pane with
/// `AppBreakpoints.compactHeight` and wraps the pane once.
class AppDensity extends InheritedWidget {
  /// Sets the density of [child] and everything under it.
  const new({required this.compact, required super.child, super.key});

  /// Whether the components under this widget take their compact sizes.
  final bool compact;

  /// Whether the nearest [AppDensity] over [context] is compact. Without
  /// one, it is not.
  static bool isCompact(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppDensity>()?.compact ??
      false;

  @override
  bool updateShouldNotify(AppDensity oldWidget) => compact != oldWidget.compact;
}
