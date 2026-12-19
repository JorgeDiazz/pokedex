import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(AppDensity, () {
    Future<List<Object>> read(WidgetTester tester, {bool? compact}) async {
      final seen = <Object>[];
      final probe = Builder(
        builder: (context) {
          seen
            ..add(AppDensity.isCompact(context))
            ..add(AppMetrics.of(context));
          return const SizedBox.shrink();
        },
      );
      await tester.pumpApp(
        compact == null ? probe : AppDensity(compact: compact, child: probe),
      );
      return seen;
    }

    testWidgets('is not compact without an $AppDensity over it', (
      tester,
    ) async {
      expect(await read(tester), equals([false, AppMetrics.regular]));
    });

    testWidgets('AC-R8 gives the compact sizes under a compact density', (
      tester,
    ) async {
      expect(
        await read(tester, compact: true),
        equals([true, AppMetrics.compact]),
      );
    });

    testWidgets('rebuilds what depends on it when it changes', (tester) async {
      await read(tester, compact: false);

      expect(
        await read(tester, compact: true),
        equals([true, AppMetrics.compact]),
      );
    });
  });

  group(AppMetrics, () {
    test('AC-R8 the compact rows and bars are smaller than the regular '
        'ones', () {
      const regular = AppMetrics.regular;
      const compact = AppMetrics.compact;

      expect(compact.rowHeight, lessThan(regular.rowHeight));
      expect(compact.sprite, lessThan(regular.sprite));
      expect(compact.chipHeight, lessThan(regular.chipHeight));
      expect(compact.statHeight, lessThan(regular.statHeight));
      expect(compact.statTrack, lessThan(regular.statTrack));
      expect(compact.radarGutter, lessThan(regular.radarGutter));
    });

    test('AC-R8 a compact row is still taller than a touch target', () {
      expect(
        AppMetrics.compact.rowHeight,
        greaterThanOrEqualTo(AppSizes.touchTarget),
      );
    });
  });

  group(AppSizes, () {
    test('AC-R8 the touch target is 48', () {
      expect(AppSizes.touchTarget, equals(48));
    });
  });

  group(AppBreakpoints, () {
    test('AC-R8 the text is large from one and a half times on', () {
      expect(AppBreakpoints.largeText, equals(1.5));
    });

    test('the two panes start where a compact height ends being enough', () {
      expect(AppBreakpoints.twoPane, greaterThan(AppBreakpoints.compactHeight));
      expect(
        AppBreakpoints.compactHeight,
        greaterThan(AppBreakpoints.compactPaneHeight),
      );
    });
  });

  group(AppSpacing, () {
    test('the scale grows from 2 to 48', () {
      const scale = [
        AppSpacing.s2,
        AppSpacing.s4,
        AppSpacing.s6,
        AppSpacing.s8,
        AppSpacing.s10,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s20,
        AppSpacing.s24,
        AppSpacing.s28,
        AppSpacing.s32,
        AppSpacing.s40,
        AppSpacing.s48,
      ];

      expect(scale, orderedEquals([...scale]..sort()));
      expect(scale.first, equals(2));
      expect(scale.last, equals(48));
    });

    test('the design is square', () {
      expect(AppRadius.none, equals(0));
      expect(AppRadius.full, greaterThan(AppSizes.touchTarget));
    });
  });
}
