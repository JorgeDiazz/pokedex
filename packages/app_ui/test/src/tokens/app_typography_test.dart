import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/checks.dart';
import '../../helpers/pump_app.dart';

List<TextStyle?> _slots(TextTheme theme) => [
  theme.displayLarge,
  theme.displayMedium,
  theme.displaySmall,
  theme.headlineLarge,
  theme.headlineMedium,
  theme.headlineSmall,
  theme.titleLarge,
  theme.titleMedium,
  theme.titleSmall,
  theme.bodyLarge,
  theme.bodyMedium,
  theme.bodySmall,
  theme.labelLarge,
  theme.labelMedium,
  theme.labelSmall,
];

void main() {
  group(AppTextStyles, () {
    test('G-U10 detects a text size under the minimum', () {
      const styles = [
        TextStyle(fontSize: 12),
        TextStyle(fontSize: 11.5),
        TextStyle(),
        null,
      ];

      expect(smallText(styles, 12), equals([11.5, null, null]));
    });

    test('AC-R8 no text of the regular scale is under 12 px', () {
      expect(
        smallText(AppTextStyles.regular.values, AppTextStyles.minimumSize),
        isEmpty,
      );
      expect(AppTextStyles.minimumSize, equals(12));
    });

    test('AC-R8 no text of the compact scale is under 11 px', () {
      expect(
        smallText(
          AppTextStyles.compact.values,
          AppTextStyles.compactMinimumSize,
        ),
        isEmpty,
      );
      expect(AppTextStyles.compactMinimumSize, equals(11));
    });

    test('AC-R8 the compact scale does go under 12 px, so the two limits '
        'are not the same check', () {
      expect(
        smallText(AppTextStyles.compact.values, AppTextStyles.minimumSize),
        isNotEmpty,
      );
    });

    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      test('G-U10 no slot of the $name text theme is under 12 px', () {
        expect(
          smallText(_slots(theme.textTheme), AppTextStyles.minimumSize),
          isEmpty,
        );
      });
    }

    test('names and numbers use the display family, with its fallbacks', () {
      final style = AppTextStyles.regular.rowName;

      expect(style.fontFamily, equals(AppFonts.display));
      expect(style.fontFamilyFallback, equals(AppFonts.displayFallback));
      expect(style.fontWeight, equals(FontWeight.w800));
    });

    test('running text uses the body family, with its fallbacks', () {
      final style = AppTextStyles.regular.body;

      expect(style.fontFamily, equals(AppFonts.body));
      expect(style.fontFamilyFallback, equals(AppFonts.bodyFallback));
      expect(style.fontWeight, equals(FontWeight.w400));
    });

    test('figures that line up use the mono family, its axis and tabular '
        'figures', () {
      final style = AppTextStyles.regular.rowNumber;

      expect(style.fontFamily, equals(AppFonts.mono));
      expect(style.fontFamilyFallback, equals(AppFonts.monoFallback));
      expect(style.fontVariations, contains(const FontVariation('MONO', 1)));
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    test('the weight goes also as the axis of a variable font', () {
      expect(
        AppTextStyles.regular.totalValue.fontVariations,
        contains(const FontVariation.weight(900)),
      );
    });

    test('the tracking of the design, in em, becomes pixels', () {
      final label = AppTextStyles.regular.label;

      expect(label.letterSpacing, closeTo(0.14 * 13, 0.001));
    });

    test('the fallbacks of the text start with the font that the Web build '
        'carries', () {
      expect(AppFonts.bodyFallback.first, equals('Roboto'));
    });

    test('the families carry the prefix of the package that declares '
        'them', () {
      expect([
        AppFonts.display,
        AppFonts.body,
        AppFonts.mono,
      ], everyElement(startsWith('packages/app_ui/')));
    });

    testWidgets('of gives the regular scale without a density', (tester) async {
      late AppTextStyles styles;

      await tester.pumpApp(
        Builder(
          builder: (context) {
            styles = AppTextStyles.of(context);
            return const SizedBox.shrink();
          },
        ),
      );

      expect(styles, same(AppTextStyles.regular));
    });

    testWidgets('of gives the compact scale under a compact density', (
      tester,
    ) async {
      late AppTextStyles styles;

      await tester.pumpApp(
        AppDensity(
          compact: true,
          child: Builder(
            builder: (context) {
              styles = AppTextStyles.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(styles, same(AppTextStyles.compact));
    });
  });
}
