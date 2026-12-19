import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group(StateBlock, () {
    Widget subject({
      StateMotifKind motif = StateMotifKind.failure,
      String motifText = '#',
      int attempt = 0,
      Widget? backdrop,
      double width = 390,
    }) => SizedBox(
      width: width,
      child: StateBlock(
        motif: motif,
        motifText: motifText,
        title: 'We could not load the Pokédex',
        body: 'The server answered with an error. Try again in a moment.',
        attempt: attempt,
        backdrop: backdrop,
        action: AppButton(label: 'Retry', onPressed: () {}),
      ),
    );

    double shift(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.byType(StateMotif),
                matching: find.byType(Transform),
              )
              .last,
        )
        .transform
        .getTranslation()
        .x;

    testWidgets('AC-U3 sits in the middle of the height it gets, with its '
        'backdrop at the top', (tester) async {
      const height = 500.0;
      await tester.pumpApp(
        SizedBox(
          width: 390,
          height: height,
          child: StateBlock(
            motif: StateMotifKind.offline,
            motifText: '#',
            title: 'No connection',
            body: 'Gengar is not saved on this device yet.',
            backdrop: const ColoredBox(color: Color(0xFF00FF00)),
            action: AppButton(label: 'Retry', onPressed: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final motif = tester.getTopLeft(find.byType(StateMotif)).dy;
      final action = tester.getBottomLeft(find.byType(AppButton)).dy;
      final backdrop = tester
          .getTopLeft(
            find.descendant(
              of: find.byType(StateBlock),
              matching: find.byType(ColoredBox),
            ),
          )
          .dy;

      expect(
        (motif - testMargin) - (height + testMargin - action),
        closeTo(AppSpacing.s28 - AppSpacing.s40, 1),
      );
      expect(backdrop - testMargin, equals(AppSpacing.s8));
    });

    testWidgets('AC-U3 shows its motif, what happened, what to do and its '
        'action', (tester) async {
      await tester.pumpApp(subject());
      await tester.pumpAndSettle();

      expect(find.byType(StateMotif), findsOneWidget);
      expect(find.text('WE COULD NOT LOAD THE POKÉDEX'), findsOneWidget);
      expect(
        find.text('The server answered with an error. Try again in a moment.'),
        findsOneWidget,
      );
      expect(find.byType(AppButton), findsOneWidget);
    });

    testWidgets('AC-R9 tells screen readers what happened when it appears', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find
              .ancestor(
                of: find.text('WE COULD NOT LOAD THE POKÉDEX'),
                matching: find.byType(Semantics),
              )
              .at(1),
        ),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(find.text('WE COULD NOT LOAD THE POKÉDEX')),
        isSemantics(isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('AC-U3 its motif is decoration for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(
        subject(motif: StateMotifKind.notFound, motifText: '#99999'),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('#99999'), findsNothing);
      handle.dispose();
    });

    testWidgets('AC-M4 its parts come in one after the other and are at '
        'rest within 900 ms', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      expect(tester.hasRunningAnimations, isTrue);

      await tester.pump(AppMotion.longest);

      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M4 a retry that fails again makes it shake its head, '
        'for 300 ms', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);
      await tester.pumpAndSettle();

      await tester.pumpApp(subject(attempt: 1), reducedMotion: false);
      await tester.pump(AppMotion.shake ~/ 10);
      final shaking = shift(tester);
      await tester.pump(AppMotion.shake);

      expect(shaking, isNot(equals(0)));
      expect(shaking.abs(), lessThanOrEqualTo(6));
      expect(shift(tester), equals(0));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 under reduced motion it does not shake', (tester) async {
      await tester.pumpApp(subject());
      await tester.pumpAndSettle();

      await tester.pumpApp(subject(attempt: 1));
      await tester.pump(AppMotion.shake ~/ 10);

      expect(shift(tester), equals(0));
      expect(await tester.comesToRest(), isTrue);
    });

    for (final theme in testThemes) {
      testWidgets('draws its backdrop behind, at the top, and hides it from '
          'screen readers, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          subject(
            motif: StateMotifKind.offline,
            backdrop: const Silhouette(
              child: ColoredBox(
                color: Color(0xFF00FF00),
                key: ValueKey('back'),
              ),
            ),
          ),
          theme: theme.data,
        );
        await tester.pumpAndSettle();

        final backdrop = tester.getRect(find.byKey(const ValueKey('back')));

        expect(backdrop.width, equals(backdrop.height));
        expect(
          backdrop.top,
          lessThan(
            tester.getRect(find.text('WE COULD NOT LOAD THE POKÉDEX')).top,
          ),
        );
        expect(
          tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
          equals(ColorFilter.mode(theme.colors.paperDeep, BlendMode.srcIn)),
        );
      });
    }

    testWidgets('AC-R8 at 200 %, in a narrow pane and compact, nothing '
        'overflows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final compact in [false, true]) {
        for (final motif in StateMotifKind.values) {
          await tester.pumpApp(
            textScale: 2,
            AppDensity(
              compact: compact,
              child: SingleChildScrollView(
                child: subject(motif: motif, motifText: '#99999', width: 300),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull, reason: '$motif $compact');
        }
      }
    });

    testWidgets('its motif grows with the width, up to a limit', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      double motifSize() =>
          tester.widget<StateMotif>(find.byType(StateMotif)).size;

      await tester.pumpApp(subject());
      final onAPhone = motifSize();
      await tester.pumpApp(subject(width: 1200));

      expect(onAPhone, closeTo(350 * 0.36, 0.01));
      expect(motifSize(), equals(230));
    });
  });

  group(StateMotif, () {
    Widget subject(StateMotifKind kind, {String text = '#'}) =>
        StateMotif(kind: kind, text: text, size: 100);

    for (final size in [100.0, 230.0]) {
      testWidgets('AC-U3 draws its numerals of ${size.round()} px closer by '
          'a hundredth of their size, as the prototype does', (tester) async {
        await tester.pumpApp(
          StateMotif(kind: StateMotifKind.notFound, text: '#0', size: size),
        );

        expect(
          tester.widget<Text>(find.text('#0')).style?.letterSpacing,
          closeTo(-0.01 * size, 1e-9),
        );
      });
    }

    testWidgets('AC-U3 a failure is the number sign and dashes', (
      tester,
    ) async {
      await tester.pumpApp(subject(StateMotifKind.failure));

      expect(find.text('#'), findsOneWidget);
      expect(
        tester.getSize(find.byType(StateMotif)).width,
        greaterThan(tester.getSize(find.text('#')).width + 150),
      );
      expect(await tester.comesToRest(), isTrue);
    });

    for (final theme in testThemes) {
      testWidgets('AC-U3 an empty list is the digits in outline,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          subject(StateMotifKind.empty, text: '#0000'),
          theme: theme.data,
        );

        final paint = tester.widget<Text>(find.text('#0000')).style?.foreground;

        expect(paint?.style, equals(PaintingStyle.stroke));
        expect(paint?.color.toARGB32(), equals(theme.colors.ink.toARGB32()));
      });
    }

    for (final theme in testThemes) {
      testWidgets('AC-U3 a number that does not exist is struck through, and '
          'the line draws itself, in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(
          subject(StateMotifKind.notFound, text: '#99999'),
          reducedMotion: false,
          theme: theme.data,
        );

        expect(
          tester.widget<Text>(find.text('#99999')).style?.color,
          equals(theme.colors.inkSoft),
        );
        expect(tester.hasRunningAnimations, isTrue);

        await tester.pump(AppMotion.longest);

        expect(await tester.comesToRest(), isTrue);
      });
    }

    testWidgets('AC-M4 the dots of no connection light up once, in 900 ms, '
        'and stop', (tester) async {
      await tester.pumpApp(
        subject(StateMotifKind.offline),
        reducedMotion: false,
      );

      await tester.pump(AppMotion.longest ~/ 2);
      final halfWay = tester.hasRunningAnimations;
      await tester.pump(AppMotion.longest ~/ 2);

      expect(halfWay, isTrue);
      expect(await tester.comesToRest(), isTrue);
    });

    for (final kind in StateMotifKind.values) {
      testWidgets('AC-M5 the motif of ${kind.name} is at rest from the '
          'first frame under reduced motion', (tester) async {
        await tester.pumpApp(subject(kind));

        expect(await tester.comesToRest(), isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('does not grow with the text size of the system: it is a '
        'drawing', (tester) async {
      await tester.pumpApp(subject(StateMotifKind.failure));
      final normal = tester.getSize(find.byType(StateMotif));

      await tester.pumpApp(textScale: 2, subject(StateMotifKind.failure));

      expect(tester.getSize(find.byType(StateMotif)), equals(normal));
    });

    testWidgets('repaints when the theme changes', (tester) async {
      for (final kind in [StateMotifKind.notFound, StateMotifKind.offline]) {
        await tester.pumpApp(subject(kind, text: '#1'));
        await tester.pumpApp(subject(kind, text: '#1'), theme: AppTheme.dark);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      }
    });
  });
}
