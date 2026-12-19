import 'package:app_ui/app_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every role of a color scheme.
List<Color> _roles(ColorScheme scheme) => [
  scheme.primary,
  scheme.onPrimary,
  scheme.primaryContainer,
  scheme.onPrimaryContainer,
  scheme.primaryFixed,
  scheme.primaryFixedDim,
  scheme.onPrimaryFixed,
  scheme.onPrimaryFixedVariant,
  scheme.secondary,
  scheme.onSecondary,
  scheme.secondaryContainer,
  scheme.onSecondaryContainer,
  scheme.secondaryFixed,
  scheme.secondaryFixedDim,
  scheme.onSecondaryFixed,
  scheme.onSecondaryFixedVariant,
  scheme.tertiary,
  scheme.onTertiary,
  scheme.tertiaryContainer,
  scheme.onTertiaryContainer,
  scheme.tertiaryFixed,
  scheme.tertiaryFixedDim,
  scheme.onTertiaryFixed,
  scheme.onTertiaryFixedVariant,
  scheme.error,
  scheme.onError,
  scheme.errorContainer,
  scheme.onErrorContainer,
  scheme.surface,
  scheme.onSurface,
  scheme.surfaceDim,
  scheme.surfaceBright,
  scheme.surfaceContainerLowest,
  scheme.surfaceContainerLow,
  scheme.surfaceContainer,
  scheme.surfaceContainerHigh,
  scheme.surfaceContainerHighest,
  scheme.onSurfaceVariant,
  scheme.outline,
  scheme.outlineVariant,
  scheme.shadow,
  scheme.scrim,
  scheme.inverseSurface,
  scheme.onInverseSurface,
  scheme.inversePrimary,
];

void main() {
  group(AppTheme, () {
    test('AC-U1 light is a light theme', () {
      expect(AppTheme.light.brightness, equals(Brightness.light));
    });

    test('AC-U1 dark is a dark theme', () {
      expect(AppTheme.dark.brightness, equals(Brightness.dark));
    });

    testWidgets(
      'is built for the platform it runs on, whichever ran before',
      variant: TargetPlatformVariant.all(),
      (tester) async {
        expect(AppTheme.light.platform, equals(defaultTargetPlatform));
        expect(AppTheme.dark.platform, equals(defaultTargetPlatform));
      },
    );

    for (final (name, theme, colors, palette) in [
      ('light', AppTheme.light, AppColors.light, AppTypePalette.light),
      ('dark', AppTheme.dark, AppColors.dark, AppTypePalette.dark),
    ]) {
      test('AC-U1 the $name theme carries its neutral colors and its type '
          'palette', () {
        expect(theme.extension<AppColors>(), same(colors));
        expect(theme.extension<AppTypePalette>(), same(palette));
      });

      test('AC-U4 every role of the $name color scheme is a neutral: the '
          'only color is the one of a type', () {
        final neutrals = {
          colors.paper,
          colors.paperDim,
          colors.paperDeep,
          colors.rule,
          colors.ink,
          colors.inkSoft,
        };

        expect(_roles(theme.colorScheme).toSet().difference(neutrals), isEmpty);
        expect(theme.scaffoldBackgroundColor, equals(colors.paper));
      });

      test('AC-U1 the $name theme writes with the ink over the paper', () {
        expect(theme.colorScheme.surface, equals(colors.paper));
        expect(theme.colorScheme.onSurface, equals(colors.ink));
        expect(theme.textTheme.bodyLarge?.color, equals(colors.ink));
        expect(theme.textTheme.displayLarge?.color, equals(colors.ink));
      });

      test('the $name theme has the type scale of the design', () {
        final text = AppTextStyles.regular;

        expect(theme.textTheme.displayLarge?.fontSize, equals(76));
        expect(
          theme.textTheme.displayLarge?.fontFamily,
          equals(text.mastTitle.fontFamily),
        );
        expect(theme.textTheme.bodyLarge?.fontFamily, equals(AppFonts.body));
      });

      test('AC-R8 the buttons of the $name theme are never under 48 by '
          '48', () {
        const target = Size.square(AppSizes.touchTarget);
        final sizes = [
          theme.filledButtonTheme.style?.minimumSize?.resolve({}),
          theme.outlinedButtonTheme.style?.minimumSize?.resolve({}),
          theme.textButtonTheme.style?.minimumSize?.resolve({}),
          theme.iconButtonTheme.style?.minimumSize?.resolve({}),
        ];

        expect(sizes, everyElement(equals(target)));
        expect(
          theme.materialTapTargetSize,
          equals(MaterialTapTargetSize.padded),
        );
      });

      test('the $name theme is square and flat, unlike a default Material '
          'app', () {
        const square = RoundedRectangleBorder();

        expect(
          theme.filledButtonTheme.style?.shape?.resolve({}),
          equals(square),
        );
        expect(theme.dialogTheme.shape, equals(square));
        expect(theme.splashFactory, equals(NoSplash.splashFactory));
        expect(theme.appBarTheme.elevation, equals(0));
        expect(theme.appBarTheme.scrolledUnderElevation, equals(0));
      });

      test('AC-M4 the $name theme takes its durations from the motion '
          'tokens', () {
        expect(
          theme.filledButtonTheme.style?.animationDuration,
          equals(AppMotion.standard.fast),
        );
        expect(
          theme.tooltipTheme.waitDuration,
          equals(AppMotion.standard.slow),
        );
      });
    }

    test('AC-U1 the themes lerp their neutral colors and their palette', () {
      final middle = ThemeData.lerp(AppTheme.light, AppTheme.dark, 0.5);

      expect(
        middle.extension<AppColors>()?.paper,
        equals(Color.lerp(AppColors.light.paper, AppColors.dark.paper, 0.5)),
      );
      expect(
        middle.extension<AppTypePalette>()?[AppType.fire].field,
        equals(
          Color.lerp(
            AppTypePalette.light[AppType.fire].field,
            AppTypePalette.dark[AppType.fire].field,
            0.5,
          ),
        ),
      );
    });
  });
}
