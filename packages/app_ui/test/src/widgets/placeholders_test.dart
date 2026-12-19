import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  Color colorOf(WidgetTester tester) => tester
      .widget<ColoredBox>(
        find.descendant(
          of: find.byType(Skeleton),
          matching: find.byType(ColoredBox),
        ),
      )
      .color;

  group(Skeleton, () {
    for (final theme in testThemes) {
      testWidgets('has the size it is given and the color next to the paper,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          const Skeleton(width: 104, height: 38),
          theme: theme.data,
        );

        expect(tester.getSize(find.byType(Skeleton)), const Size(104, 38));
        expect(colorOf(tester), equals(theme.colors.paperDim));
      });
    }

    testWidgets('AC-M5 stays still without a pulse over it', (tester) async {
      await tester.pumpApp(const Skeleton(width: 10, height: 10));

      expect(await tester.comesToRest(), isTrue);
    });
  });

  group(SkeletonPulse, () {
    const subject = SkeletonPulse(child: Skeleton(width: 10, height: 10));

    testWidgets('hides the placeholder for the first 150 ms, so a '
        'fast load never flashes one', (tester) async {
      await tester.pumpApp(subject);
      Visibility visibility() => tester.widget(find.byType(Visibility));

      final atFirst = visibility().visible;
      await tester.pump(AppMotion.hold);
      final atRest = await tester.comesToRest();

      expect(atFirst, isFalse);
      expect(atRest, isTrue);
      expect(visibility().visible, isTrue);
    });

    for (final theme in testThemes) {
      testWidgets('AC-M4 breathes between two surface tones, 900 ms each '
          'way, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject, reducedMotion: false, theme: theme.data);

        final atRest = colorOf(tester);
        await tester.pump(AppMotion.standard.pulse);
        final atPeak = colorOf(tester);
        await tester.pump(AppMotion.standard.pulse);

        expect(atRest, equals(theme.colors.paperDim));
        expect(atPeak, equals(theme.colors.paperDeep));
        expect(colorOf(tester), equals(theme.colors.paperDim));
      });
    }

    for (final theme in testThemes) {
      testWidgets('AC-M5 does not pulse under reduced motion,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject, theme: theme.data);

        await tester.pump(AppMotion.standard.pulse);

        expect(colorOf(tester), equals(theme.colors.paperDim));
        expect(await tester.comesToRest(), isTrue);
      });
    }

    for (final theme in testThemes) {
      testWidgets('AC-M5 stops pulsing when the system starts to ask for less '
          'motion, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject, reducedMotion: false, theme: theme.data);
        await tester.pump(AppMotion.standard.pulse);

        await tester.pumpApp(subject, theme: theme.data);
        await tester.pump();

        expect(colorOf(tester), equals(theme.colors.paperDim));
        expect(await tester.comesToRest(), isTrue);
      });
    }
  });

  group(SkeletonRow, () {
    testWidgets('AC-L5 has the height of a row of the list', (tester) async {
      await tester.pumpApp(const SkeletonRow());

      expect(tester.getSize(find.byType(SkeletonRow)).height, equals(88));
      expect(find.byType(Skeleton), findsNWidgets(3));
    });

    testWidgets('has the height of a compact row under a compact density', (
      tester,
    ) async {
      await tester.pumpApp(
        const AppDensity(compact: true, child: SkeletonRow()),
      );

      expect(tester.getSize(find.byType(SkeletonRow)).height, equals(56));
    });

    testWidgets('gives its name a different width by position', (tester) async {
      await tester.pumpApp(
        const Column(children: [SkeletonRow(), SkeletonRow(index: 1)]),
      );
      double nameWidth(int row) => tester
          .getSize(
            find
                .descendant(
                  of: find.byType(SkeletonRow).at(row),
                  matching: find.byType(Skeleton),
                )
                .last,
          )
          .width;

      expect(nameWidth(0), isNot(equals(nameWidth(1))));
    });
  });

  group(LoadingLabel, () {
    double opacityOf(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(LoadingLabel),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    testWidgets('waits a second before it shows', (tester) async {
      await tester.pumpApp(const LoadingLabel('Loading'), reducedMotion: false);

      await tester.pump(AppMotion.patience);
      final afterTheWait = opacityOf(tester);
      await tester.pumpAndSettle();

      expect(afterTheWait, closeTo(0, 0.001));
      expect(opacityOf(tester), equals(1));
      expect(find.text('LOADING'), findsOneWidget);
    });

    testWidgets('AC-M5 is there from the start under reduced motion', (
      tester,
    ) async {
      await tester.pumpApp(const LoadingLabel('Loading'));

      expect(opacityOf(tester), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-R9 tells screen readers when it appears', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(const LoadingLabel('Loading'));

      expect(
        tester.getSemantics(find.text('LOADING')),
        isSemantics(label: 'LOADING', isLiveRegion: true),
      );
      handle.dispose();
    });
  });

  group(SpritePlaceholder, () {
    testWidgets('AC-L13 shows its sign in a square frame', (tester) async {
      await tester.pumpApp(
        const SizedBox(width: 96, child: SpritePlaceholder(glyph: '?')),
      );

      expect(
        tester.getSize(find.byType(SpritePlaceholder)),
        const Size.square(96),
      );
      expect(find.text('?'), findsOneWidget);
    });

    testWidgets('is decoration for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(
        const SizedBox(width: 96, child: SpritePlaceholder(glyph: '?')),
      );

      expect(find.bySemanticsLabel('?'), findsNothing);
      handle.dispose();
    });

    testWidgets('repaints its frame when the theme changes', (tester) async {
      const subject = SizedBox(width: 96, child: SpritePlaceholder(glyph: '?'));
      await tester.pumpApp(subject);

      await tester.pumpApp(subject, theme: AppTheme.dark);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.text('?')).style?.color,
        equals(AppColors.dark.inkSoft),
      );
    });
  });

  group(DataSkeleton, () {
    List<Size> sizesOf(WidgetTester tester) {
      final blocks = find.byType(Skeleton);
      return [
        for (var index = 0; index < blocks.evaluate().length; index++)
          tester.getSize(blocks.at(index)),
      ];
    }

    testWidgets('AC-D2 has the shape of the data of a detail: two types, two '
        'measures, a heading and six stats as wide as the data', (
      tester,
    ) async {
      await tester.pumpApp(const SizedBox(width: 350, child: DataSkeleton()));
      await tester.pump(AppMotion.hold);

      final sizes = sizesOf(tester);
      expect(sizes, hasLength(11));
      expect(
        sizes.take(2).map((size) => size.height),
        everyElement(AppMetrics.regular.chipHeight),
      );
      expect(
        sizes.skip(5).map((size) => (size.width, size.height)),
        everyElement(equals((350.0, AppMetrics.regular.statTrack))),
      );
    });

    testWidgets('AC-D2 takes the compact sizes in a pane with little height', (
      tester,
    ) async {
      await tester.pumpApp(
        const AppDensity(
          compact: true,
          child: SizedBox(width: 350, child: DataSkeleton()),
        ),
      );
      await tester.pump(AppMotion.hold);

      final sizes = sizesOf(tester);
      expect(sizes.first.height, equals(AppMetrics.compact.chipHeight));
      expect(sizes.last.height, equals(AppMetrics.compact.statTrack));
    });
  });
}
