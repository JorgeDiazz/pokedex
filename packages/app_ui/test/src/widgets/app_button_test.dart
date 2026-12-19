import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(AppButton, () {
    testWidgets('shows its label in capitals and calls onPressed', (
      tester,
    ) async {
      var presses = 0;
      await tester.pumpApp(
        AppButton(label: 'Retry', onPressed: () => presses++),
      );

      await tester.tap(find.text('RETRY'));

      expect(presses, equals(1));
    });

    for (final variant in AppButtonVariant.values) {
      testWidgets('AC-R8 the ${variant.name} button is at least 48 tall and '
          'is drawn that tall', (tester) async {
        await tester.pumpApp(
          AppButton(label: 'Retry', variant: variant, onPressed: () {}),
        );

        expect(
          tester.getSize(find.byType(AppButton)).height,
          greaterThanOrEqualTo(48),
        );
        expect(undersizedControls(tester), isEmpty);
      });
    }

    for (final theme in testThemes) {
      testWidgets('the filled button is a block of ink with the text in '
          'paper, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          AppButton(label: 'Retry', onPressed: () {}),
          theme: theme.data,
        );

        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(Container),
          ),
        );

        expect(
          (box.decoration! as BoxDecoration).color,
          equals(theme.colors.ink),
        );
        expect(
          tester.widget<Text>(find.text('RETRY')).style?.color,
          equals(theme.colors.paper),
        );
      });

      testWidgets('the outlined button is an outline of ink with the '
          'text in ink, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          AppButton(
            label: 'Retry',
            variant: AppButtonVariant.outlined,
            onPressed: () {},
          ),
          theme: theme.data,
        );

        final decoration =
            tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byType(AppButton),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration;

        expect(decoration.color, isNull);
        expect(decoration.border?.top.color, equals(theme.colors.ink));
        expect(
          tester.widget<Text>(find.text('RETRY')).style?.color,
          equals(theme.colors.ink),
        );
      });
    }

    testWidgets('while busy it shows a spinner, keeps its size and does not '
        'answer', (tester) async {
      var presses = 0;
      await tester.pumpApp(
        AppButton(label: 'Retry', onPressed: () => presses++),
      );
      final idle = tester.getSize(find.byType(AppButton));

      await tester.pumpApp(
        AppButton(label: 'Retry', busy: true, onPressed: () => presses++),
      );
      await tester.tap(find.byType(AppButton));

      expect(find.byType(BusySpinner), findsOneWidget);
      expect(tester.getSize(find.byType(AppButton)), equals(idle));
      expect(presses, isZero);
    });

    for (final theme in testThemes) {
      testWidgets('a disabled button is paler than an enabled one, in the '
          '${theme.name} theme', (tester) async {
        await tester.pumpApp(
          const AppButton(label: 'Retry', onPressed: null),
          theme: theme.data,
        );

        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(Container),
          ),
        );

        expect(
          (box.decoration! as BoxDecoration).color,
          equals(theme.colors.inkSoft),
        );
      });
    }

    testWidgets('AC-R8 a long label at 200 % does not overflow', (
      tester,
    ) async {
      await tester.pumpApp(
        textScale: 2,
        SizedBox(
          width: 200,
          child: AppButton(label: 'Back to the list', onPressed: () {}),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group(AppIconButton, () {
    Widget subject({bool busy = false, VoidCallback? onPressed}) =>
        AppIconButton(
          icon: AppIcons.refresh,
          semanticLabel: 'Refresh the list',
          busy: busy,
          onPressed: onPressed ?? () {},
        );

    testWidgets('AC-R8 is a square of 48 with a label for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(tester.getSize(find.byType(AppIconButton)), const Size.square(48));
      expect(find.bySemanticsLabel('Refresh the list'), findsOneWidget);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('calls onPressed on a tap', (tester) async {
      var presses = 0;
      await tester.pumpApp(subject(onPressed: () => presses++));

      await tester.tap(find.byType(AppIconButton));

      expect(presses, equals(1));
    });

    testWidgets('AC-M4 its icon turns while busy', (tester) async {
      await tester.pumpApp(subject(busy: true), reducedMotion: false);

      expect(find.byType(RotationTransition), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('AC-M5 its icon stays still while busy under reduced '
        'motion', (tester) async {
      await tester.pumpApp(subject(busy: true));

      expect(find.byType(RotationTransition), findsNothing);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('draws its icon in the color it is given', (tester) async {
      const color = Color(0xFF123456);
      await tester.pumpApp(
        AppIconButton(
          icon: AppIcons.back,
          semanticLabel: 'Back',
          color: color,
          onPressed: () {},
        ),
      );

      expect(tester.widget<AppIcon>(find.byType(AppIcon)).color, color);
    });
  });

  group(BusySpinner, () {
    testWidgets('AC-M4 keeps turning under reduced motion, because it is a '
        'loader', (tester) async {
      await tester.pumpApp(const BusySpinner(color: Color(0xFF000000)));

      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('turns in eight steps', (tester) async {
      await tester.pumpApp(const BusySpinner(color: Color(0xFF000000)));
      double angle() {
        final matrix = tester
            .widget<Transform>(
              find.descendant(
                of: find.byType(BusySpinner),
                matching: find.byType(Transform),
              ),
            )
            .transform;
        return matrix.entry(1, 0);
      }

      final atStart = angle();
      await tester.pump(AppMotion.spin ~/ 16);
      final withinTheStep = angle();
      await tester.pump(AppMotion.spin ~/ 8);

      expect(withinTheStep, equals(atStart));
      expect(angle(), isNot(equals(atStart)));
    });
  });

  group(AppIcon, () {
    for (final icon in AppIcons.values) {
      testWidgets('draws ${icon.name} on a box of 24', (tester) async {
        await tester.pumpApp(AppIcon(icon));

        expect(tester.getSize(find.byType(AppIcon)), const Size.square(24));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('repaints when its color changes', (tester) async {
      await tester.pumpApp(const AppIcon(AppIcons.saved, size: 22));
      await tester.pumpApp(
        const AppIcon(AppIcons.saved, size: 22, color: Color(0xFF00FF00)),
      );

      expect(tester.getSize(find.byType(AppIcon)), const Size.square(22));
    });
  });
}
