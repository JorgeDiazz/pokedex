import 'package:material_ui/material_ui.dart';

/// The light and dark themes of the app.
abstract final class AppTheme {
  static const _seedColor = Color(0xFFDC0A2D);

  /// The theme for [Brightness.light].
  static final ThemeData light = _fromSeed(Brightness.light);

  /// The theme for [Brightness.dark].
  static final ThemeData dark = _fromSeed(Brightness.dark);

  static ThemeData _fromSeed(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    ),
  );
}
