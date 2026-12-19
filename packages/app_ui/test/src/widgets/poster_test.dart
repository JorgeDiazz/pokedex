import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  final fire = AppTypePalette.light[AppType.fire];
  final flying = AppTypePalette.light[AppType.flying];
  const sprite = ColoredBox(color: Color(0xFF00FF00), key: ValueKey('sprite'));
  const artwork = ColoredBox(color: Color(0xFF0000FF), key: ValueKey('art'));

  group(Poster, () {
    Widget subject({
      String? name = 'Charizard',
      TypeColors? primary,
      TypeColors? secondary,
      Widget? spriteImage = sprite,
      Widget? artworkImage,
      bool landscape = false,
      Size size = const Size(390, 473),
      FocusNode? nameFocusNode,
    }) => SizedBox.fromSize(
      size: size,
      child: Poster(
        number: '#0006',
        ghost: '0006',
        name: name,
        primary: primary,
        secondary: secondary,
        sprite: spriteImage,
        artwork: artworkImage,
        artworkSemanticLabel: 'Official artwork of Charizard',
        landscape: landscape,
        nameFocusNode: nameFocusNode,
      ),
    );

    double opacityOver(WidgetTester tester, Key key) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byKey(key),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('AC-D7 shows the number from the first instant, also '
        'without a name or types', (tester) async {
      await tester.pumpApp(subject(name: null));

      expect(find.text('#0006'), findsOneWidget);
      expect(find.text('0006'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-D7 shows the name in capitals, as a heading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(
        tester.getSemantics(find.text('CHARIZARD')),
        isSemantics(label: 'CHARIZARD', isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('the giant number is decoration for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject());

      expect(find.bySemanticsLabel('0006'), findsNothing);
      handle.dispose();
    });

    testWidgets('AC-D7 is a little over half of its pane, and never under '
        '400', (tester) async {
      expect(Poster.heightFor(844), closeTo(472.6, 0.1));
      expect(Poster.heightFor(390), equals(400));
    });

    testWidgets('AC-D7 the artwork hangs under the field', (tester) async {
      await tester.pumpApp(subject());

      expect(
        tester.getBottomLeft(find.byKey(const ValueKey('sprite'))).dy,
        equals(tester.getBottomLeft(find.byType(Poster)).dy + Poster.overhang),
      );
    });

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      final flying = theme.palette[AppType.flying];
      testWidgets('AC-U4 writes over the field with the ink before the types '
          'are known and with the text color of the type after,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(), theme: theme.data);
        final before = tester.widget<Text>(find.text('CHARIZARD')).style?.color;

        await tester.pumpApp(
          subject(primary: fire, secondary: flying),
          theme: theme.data,
        );

        expect(before, equals(theme.colors.ink));
        expect(
          tester.widget<Text>(find.text('CHARIZARD')).style?.color,
          equals(fire.onField),
        );
      });
    }

    testWidgets('AC-M2 the color floods the field in 400 ms when the types '
        'arrive', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      expect(await tester.comesToRest(), isTrue);

      await tester.pumpApp(
        subject(primary: fire, secondary: flying),
        reducedMotion: false,
      );
      await tester.pump(AppMotion.standard.emphasis ~/ 2);
      final flooding = tester.hasRunningAnimations;
      await tester.pump(AppMotion.standard.emphasis ~/ 2);

      expect(flooding, isTrue);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M2 a detail that is already saved floods as it '
        'appears', (tester) async {
      await tester.pumpApp(subject(primary: fire), reducedMotion: false);

      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(AppMotion.standard.emphasis);
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('AC-M5 under reduced motion the color fades in, in 150 '
        'ms', (tester) async {
      await tester.pumpApp(subject());

      await tester.pumpApp(subject(primary: fire));
      await tester.pump(AppMotion.lessMotion.emphasis);

      expect(AppMotion.lessMotion.emphasis.inMilliseconds, equals(150));
      expect(await tester.comesToRest(), isTrue);
    });

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      testWidgets('goes back to the neutral field when the types go away,'
          ' in the ${theme.name} theme', (tester) async {
        await tester.pumpApp(subject(primary: fire), theme: theme.data);
        await tester.pumpAndSettle();

        await tester.pumpApp(subject(), theme: theme.data);

        expect(
          tester.widget<Text>(find.text('CHARIZARD')).style?.color,
          equals(theme.colors.ink),
        );
        expect(await tester.comesToRest(), isTrue);
      });
    }

    testWidgets('AC-M1 the artwork dissolves over the sprite and settles on '
        'a spring', (tester) async {
      await tester.pumpApp(subject(), reducedMotion: false);

      await tester.pumpApp(
        subject(artworkImage: artwork),
        reducedMotion: false,
      );
      final spriteAtFirst = opacityOver(tester, const ValueKey('sprite'));
      final settle = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('art')),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      final scaleAtFirst = settle.scale.value;
      await tester.pumpAndSettle();

      expect(spriteAtFirst, equals(1));
      expect(scaleAtFirst, equals(0.94));
      expect(opacityOver(tester, const ValueKey('sprite')), equals(0));
      expect(opacityOver(tester, const ValueKey('art')), equals(1));
      expect(settle.scale.value, closeTo(1, 0.002));
    });

    testWidgets('AC-M5 under reduced motion the artwork cross-fades without '
        'the spring', (tester) async {
      await tester.pumpApp(subject());

      await tester.pumpApp(subject(artworkImage: artwork));
      final settle = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('art')),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      final scaleAtFirst = settle.scale.value;
      await tester.pump(AppMotion.lessMotion.base);

      expect(scaleAtFirst, equals(1));
      expect(opacityOver(tester, const ValueKey('art')), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('shows the sprite again when the artwork goes away', (
      tester,
    ) async {
      await tester.pumpApp(subject(artworkImage: artwork));
      await tester.pumpAndSettle();

      await tester.pumpApp(subject());

      expect(opacityOver(tester, const ValueKey('sprite')), equals(1));
    });

    testWidgets('the artwork is an image with its label for screen '
        'readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject(artworkImage: artwork));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Official artwork of Charizard'),
        ),
        isSemantics(label: 'Official artwork of Charizard', isImage: true),
      );
      handle.dispose();
    });

    testWidgets('at the side of a pane the name goes to the bottom and the '
        'artwork to the middle', (tester) async {
      await tester.pumpApp(
        subject(landscape: true, size: const Size(396, 520), primary: fire),
      );
      await tester.pumpAndSettle();
      final poster = tester.getRect(find.byType(Poster));

      expect(
        tester.getCenter(find.text('CHARIZARD')).dy,
        greaterThan(poster.center.dy),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('sprite'))).dy,
        closeTo(poster.top + poster.height * 0.46, 0.5),
      );
    });

    for (final (layout, landscape, size, expected) in [
      // At the side: as wide as 60 % of the height, its middle at 46 % of
      // the height and hanging 13.3 % of the width past the end.
      (
        'at the side of a pane',
        true,
        const Size(396, 520),
        const Rect.fromLTWH(396 * 1.133 - 312, 520 * 0.46 - 156, 312, 312),
      ),
      // Over the data: 78 % of the width up to 300, in the middle, hanging
      // 48 under the field.
      (
        'over the data',
        false,
        const Size(390, 473),
        const Rect.fromLTWH(45, 473 + 48 - 300, 300, 300),
      ),
    ]) {
      testWidgets('draws its artwork where the prototype puts it, $layout', (
        tester,
      ) async {
        await tester.pumpApp(subject(landscape: landscape, size: size));
        final poster = tester.getRect(find.byType(Poster));

        final drawn = tester
            .getRect(find.byKey(const ValueKey('sprite')))
            .shift(-poster.topLeft);

        for (final (side, value, at) in [
          ('left', drawn.left, expected.left),
          ('top', drawn.top, expected.top),
          ('right', drawn.right, expected.right),
          ('bottom', drawn.bottom, expected.bottom),
        ]) {
          expect(value, closeTo(at, 0.5), reason: side);
        }
      });
    }

    testWidgets('AC-R5 its name can take the keyboard focus', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpApp(subject(nameFocusNode: focusNode));

      focusNode.requestFocus();
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('AC-R5 its name shows the focus ring while the keyboard has '
        'put the focus on it', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await tester.pumpApp(subject(nameFocusNode: focusNode));
      Iterable<CustomPainter?> rings() => tester
          .widgetList<CustomPaint>(
            find.ancestor(
              of: find.byType(FitText).last,
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.foregroundPainter)
          .whereType<FocusRingPainter>();

      expect(rings(), isEmpty);

      focusNode.requestFocus();
      await tester.pump();

      expect(rings(), hasLength(1));
    });

    testWidgets('AC-R8 a long name at 200 % shrinks to the width, compact '
        'or not', (tester) async {
      for (final compact in [false, true]) {
        await tester.pumpApp(
          textScale: 2,
          AppDensity(
            compact: compact,
            child: subject(
              name: 'Tapu Fini Extraordinarily Long',
              landscape: compact,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      }
    });
  });

  group(PosterBar, () {
    Widget subject({required bool collapsed, TypeColors? primary}) => SizedBox(
      width: 390,
      child: Builder(
        builder: (context) => PosterBar(
          title: '#0006 Charizard',
          collapsed: collapsed,
          primary: primary,
          leading: AppIconButton(
            icon: AppIcons.back,
            semanticLabel: 'Back to the list',
            color: PosterBar.foregroundOf(context, primary),
            onPressed: () {},
          ),
        ),
      ),
    );

    double titleOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text('#0006 CHARIZARD'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    for (final (width, scale) in [(390.0, 1.0), (390.0, 2.0), (1000.0, 2.0)]) {
      testWidgets('AC-R8 its way back at 48 does not overlap its title, '
          '$width wide with the text at ${scale * 100} %', (tester) async {
        await tester.pumpApp(
          textScale: scale,
          SizedBox(
            width: width,
            child: Builder(
              builder: (context) => PosterBar(
                title: '#0006 Charizard',
                collapsed: true,
                primary: fire,
                leading: AppIconButton(
                  icon: AppIcons.back,
                  semanticLabel: 'Back to the list',
                  color: PosterBar.foregroundOf(context, fire),
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          textsUnder(
            tester,
            find.byType(AppIconButton),
            find.descendant(
              of: find.byType(PosterBar),
              matching: find.byType(RichText),
            ),
          ),
          isEmpty,
        );
      });
    }

    testWidgets('is 56 tall and holds the way back', (tester) async {
      await tester.pumpApp(subject(collapsed: false));

      expect(tester.getSize(find.byType(PosterBar)), const Size(390, 56));
      expect(find.byType(AppIconButton), findsOneWidget);
    });

    testWidgets('hides its title over the poster and shows it once the '
        'poster has scrolled away', (tester) async {
      await tester.pumpApp(subject(collapsed: false));
      final over = titleOpacity(tester);

      await tester.pumpApp(subject(collapsed: true));
      await tester.pumpAndSettle();

      expect(over, equals(0));
      expect(titleOpacity(tester), equals(1));
    });

    testWidgets('its title repeats the poster, so screen readers skip it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject(collapsed: true));

      expect(find.bySemanticsLabel('#0006 CHARIZARD'), findsNothing);
      handle.dispose();
    });

    for (final theme in testThemes) {
      final fire = theme.palette[AppType.fire];
      testWidgets('AC-U4 what sits on the bar uses the text color of the '
          'type, or the ink while there is none, in the ${theme.name} theme', (
        tester,
      ) async {
        await tester.pumpApp(subject(collapsed: true), theme: theme.data);
        final before = tester.widget<AppIcon>(find.byType(AppIcon)).color;

        await tester.pumpApp(
          subject(collapsed: true, primary: fire),
          theme: theme.data,
        );

        expect(before, equals(theme.colors.ink));
        expect(
          tester.widget<AppIcon>(find.byType(AppIcon)).color,
          equals(fire.onField),
        );
        expect(
          tester.widget<Text>(find.text('#0006 CHARIZARD')).style?.color,
          equals(fire.onField),
        );
      });
    }

    testWidgets('AC-M5 under reduced motion its title does not rise', (
      tester,
    ) async {
      await tester.pumpApp(subject(collapsed: false));

      expect(
        tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset,
        equals(Offset.zero),
      );
    });

    testWidgets('AC-M4 its title rises as it appears', (tester) async {
      await tester.pumpApp(subject(collapsed: false), reducedMotion: false);

      expect(
        tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset.dy,
        greaterThan(0),
      );
    });
  });
}
