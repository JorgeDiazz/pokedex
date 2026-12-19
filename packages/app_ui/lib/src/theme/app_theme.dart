import 'package:app_ui/src/tokens/app_colors.dart';
import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:app_ui/src/tokens/app_sizes.dart';
import 'package:app_ui/src/tokens/app_spacing.dart';
import 'package:app_ui/src/tokens/app_type_palette.dart';
import 'package:app_ui/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// The light and dark themes of the app, built from the tokens (AC-U1).
///
/// Every Material component is restyled here, so nothing looks like a
/// default Material app: neutral surfaces, square corners, ink instead of a
/// brand color, no splash and no elevation.
abstract final class AppTheme {
  /// The theme for [Brightness.light].
  ///
  /// It is built on each read: a theme takes the platform that runs when it
  /// is built, and one kept from the first read would keep that platform,
  /// in a test of another platform too.
  static ThemeData get light =>
      _build(Brightness.light, AppColors.light, AppTypePalette.light);

  /// The theme for [Brightness.dark], built on each read like [light].
  static ThemeData get dark =>
      _build(Brightness.dark, AppColors.dark, AppTypePalette.dark);

  static const _square = RoundedRectangleBorder();
  static const _target = Size.square(AppSizes.touchTarget);

  static ThemeData _build(
    Brightness brightness,
    AppColors colors,
    AppTypePalette palette,
  ) {
    final text = AppTextStyles.regular;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.ink,
      onPrimary: colors.paper,
      secondary: colors.ink,
      onSecondary: colors.paper,
      error: colors.ink,
      onError: colors.paper,
      surface: colors.paper,
      onSurface: colors.ink,
      onSurfaceVariant: colors.inkSoft,
      surfaceContainerLowest: colors.paper,
      surfaceContainerLow: colors.paper,
      surfaceContainer: colors.paperDim,
      surfaceContainerHigh: colors.paperDim,
      surfaceContainerHighest: colors.paperDeep,
      outline: colors.inkSoft,
      outlineVariant: colors.rule,
      inverseSurface: colors.ink,
      onInverseSurface: colors.paper,
      inversePrimary: colors.paper,
      shadow: colors.ink,
      scrim: colors.ink,
      surfaceTint: colors.paper,
    );
    const buttonShape = WidgetStatePropertyAll<OutlinedBorder>(_square);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.paper,
      canvasColor: colors.paper,
      fontFamily: AppFonts.body,
      fontFamilyFallback: AppFonts.bodyFallback,
      textTheme: text.textTheme.apply(
        bodyColor: colors.ink,
        displayColor: colors.ink,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: colors.paper.withValues(alpha: 0),
      hoverColor: colors.paperDim,
      focusColor: colors.paperDim,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      extensions: [colors, palette],
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: AppSizes.bar,
        titleSpacing: AppSpacing.s4,
        titleTextStyle: text.barTitle.copyWith(color: colors.ink),
      ),
      dividerTheme: DividerThemeData(
        color: colors.rule,
        thickness: AppSizes.hairline,
        space: AppSizes.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(_target),
          shape: buttonShape,
          textStyle: WidgetStatePropertyAll(text.button),
          animationDuration: AppMotion.standard.fast,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(_target),
          shape: buttonShape,
          side: WidgetStatePropertyAll(
            BorderSide(color: colors.ink, width: AppSizes.stroke),
          ),
          textStyle: WidgetStatePropertyAll(text.buttonSmall),
          animationDuration: AppMotion.standard.fast,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(_target),
          shape: buttonShape,
          textStyle: WidgetStatePropertyAll(text.buttonSmall),
          animationDuration: AppMotion.standard.fast,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(_target),
          shape: buttonShape,
          foregroundColor: WidgetStatePropertyAll(colors.ink),
          animationDuration: AppMotion.standard.fast,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.ink,
        linearTrackColor: colors.paperDeep,
        linearMinHeight: AppSizes.rule,
        borderRadius: BorderRadius.zero,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(colors.inkSoft),
        radius: Radius.zero,
        thickness: const WidgetStatePropertyAll(AppSpacing.s8),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: colors.ink),
        textStyle: text.tip.copyWith(color: colors.paper),
        waitDuration: AppMotion.standard.slow,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.paper,
        shape: _square,
        elevation: 0,
        titleTextStyle: text.rowName.copyWith(color: colors.ink),
        contentTextStyle: text.body.copyWith(color: colors.inkSoft),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.ink,
        contentTextStyle: text.notice.copyWith(color: colors.paper),
        elevation: 0,
        shape: _square,
        behavior: SnackBarBehavior.fixed,
      ),
    );
  }
}
