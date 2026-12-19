import 'package:app_ui/app_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

void main() {
  group(Pressable, () {
    late int presses;
    late List<Set<WidgetState>> seen;

    setUp(() {
      presses = 0;
      seen = [];
    });

    Widget subject({
      bool enabled = true,
      double side = 10,
      FocusNode? focusNode,
      ValueChanged<bool>? onHighlightChanged,
      bool? selected,
      bool? expanded,
    }) => Pressable(
      onPressed: enabled ? () => presses++ : null,
      semanticLabel: 'Open',
      focusNode: focusNode,
      selected: selected,
      expanded: expanded,
      onHighlightChanged: onHighlightChanged,
      builder: (context, states) {
        seen.add(states);
        return ColoredBox(
          color: AppColors.light.ink,
          child: SizedBox.square(dimension: side),
        );
      },
    );

    bool hasFocusRing(WidgetTester tester) => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(Pressable),
            matching: find.byType(CustomPaint),
          ),
        )
        .any((paint) => paint.foregroundPainter != null);

    testWidgets('AC-R8 is drawn at 48 by 48 even around something tiny', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      expect(tester.getSize(find.byType(Pressable)), const Size.square(48));
      expect(undersizedControls(tester), isEmpty);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('AC-R8 grows with what it holds', (tester) async {
      await tester.pumpApp(subject(side: 120));

      expect(tester.getSize(find.byType(Pressable)), const Size.square(120));
    });

    testWidgets('G-U10 detects a control that is drawn smaller than 48', (
      tester,
    ) async {
      await tester.pumpApp(SizedBox.square(dimension: 40, child: subject()));

      expect(
        undersizedControls(tester),
        equals([
          'Open touch area: Size(40.0, 40.0)',
          'Open surface: Size(40.0, 40.0)',
        ]),
      );
      await expectLater(
        tester,
        doesNotMeetGuideline(androidTapTargetGuideline),
      );
    });

    testWidgets('G-U10 detects a control that draws a surface smaller than '
        'its touch area of 48', (tester) async {
      await tester.pumpApp(
        Pressable(
          onPressed: () {},
          semanticLabel: 'Open',
          builder: (context, states) => Center(
            child: ColoredBox(
              color: AppColors.light.ink,
              child: const SizedBox(width: 120, height: 36),
            ),
          ),
        ),
      );

      expect(
        undersizedControls(tester),
        equals(['Open surface: Size(120.0, 36.0)']),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('G-U10 detects a control that draws no surface at all', (
      tester,
    ) async {
      await tester.pumpApp(
        Pressable(
          onPressed: () {},
          semanticLabel: 'Open',
          builder: (context, states) => const SizedBox.square(dimension: 48),
        ),
      );

      expect(
        undersizedControls(tester),
        equals(['Open surface: Size(0.0, 0.0)']),
      );
    });

    testWidgets('G-U10 an option without a surface of its own is seen as its '
        'share of the outline around it', (tester) async {
      await tester.pumpApp(
        DecoratedBox(
          decoration: BoxDecoration(border: Border.all()),
          child: Pressable(
            onPressed: () {},
            semanticLabel: 'Open',
            builder: (context, states) => const SizedBox.square(dimension: 48),
          ),
        ),
      );

      expect(undersizedControls(tester), isEmpty);
    });

    testWidgets('G-U10 what an icon-only control shows in an overlay is '
        'measured like any other control', (tester) async {
      await tester.pumpApp(const _OpenIconOnly());

      expect(
        undersizedControls(tester, iconOnly: const {_OpenIconOnly}),
        equals(['Inside surface: Size(16.0, 16.0)']),
      );
    });

    testWidgets('G-U10 the icon-only controls are measured by their touch '
        'area alone, and are named in one place', (tester) async {
      await tester.pumpApp(
        Column(
          children: [
            AppIconButton(
              icon: AppIcons.refresh,
              semanticLabel: 'Refresh',
              onPressed: () {},
            ),
            const InfoTip(semanticLabel: 'Scale', title: 'Scale', rows: []),
          ],
        ),
      );

      expect(iconOnlyControls, equals({AppIconButton, InfoTip}));
      expect(undersizedControls(tester), isEmpty);
      expect(
        undersizedControls(tester, iconOnly: const {}),
        equals([
          'Refresh surface: Size(0.0, 0.0)',
          'Scale surface: Size(26.0, 26.0)',
        ]),
      );
    });

    testWidgets('G-U10 a transparent fill is not a surface that is seen', (
      tester,
    ) async {
      await tester.pumpApp(
        Pressable(
          onPressed: () {},
          semanticLabel: 'Open',
          builder: (context, states) => ColoredBox(
            color: AppColors.light.ink.withValues(alpha: 0),
            child: const SizedBox.square(dimension: 48),
          ),
        ),
      );

      expect(
        undersizedControls(tester),
        equals(['Open surface: Size(0.0, 0.0)']),
      );
    });

    testWidgets('calls onPressed on a tap', (tester) async {
      await tester.pumpApp(subject());

      await tester.tap(find.byType(Pressable));

      expect(presses, equals(1));
    });

    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      testWidgets('AC-R5 calls onPressed with ${key.keyLabel} when it has the '
          'focus', (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        await tester.pumpApp(subject(focusNode: focusNode));

        focusNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(key);

        expect(presses, equals(1));
      });
    }

    testWidgets('does nothing when it is disabled', (tester) async {
      await tester.pumpApp(subject(enabled: false));

      await tester.tap(find.byType(Pressable));

      expect(presses, isZero);
      expect(seen.last, equals({WidgetState.disabled}));
    });

    testWidgets('tells its builder while it is pressed', (tester) async {
      await tester.pumpApp(subject());

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Pressable)),
      );
      await tester.pump();
      final whilePressed = seen.last;
      await gesture.up();
      await tester.pump();

      expect(whilePressed, contains(WidgetState.pressed));
      expect(seen.last, isNot(contains(WidgetState.pressed)));
    });

    testWidgets('lets go of the press when the gesture is cancelled', (
      tester,
    ) async {
      await tester.pumpApp(subject());

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Pressable)),
      );
      await tester.pump();
      await gesture.cancel();
      await tester.pump();

      expect(seen.last, isNot(contains(WidgetState.pressed)));
      expect(presses, isZero);
    });

    testWidgets('AC-R6 tells its builder while the pointer is over it, and '
        'shows the click cursor', (tester) async {
      final highlights = <bool>[];
      await tester.pumpApp(subject(onHighlightChanged: highlights.add));
      // As on the Web and on a desktop, where the pointer is a mouse.
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(400, 400));
      await mouse.moveTo(tester.getCenter(find.byType(Pressable)));
      await tester.pump();

      expect(seen.last, contains(WidgetState.hovered));
      expect(highlights, equals([true]));
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        equals(SystemMouseCursors.click),
      );

      await mouse.moveTo(const Offset(400, 400));
      await tester.pump();

      expect(highlights, equals([true, false]));
    });

    testWidgets('AC-R5 shows the focus ring when the keyboard brings the '
        'focus', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpApp(subject(focusNode: focusNode));
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      expect(hasFocusRing(tester), isFalse);

      focusNode.requestFocus();
      await tester.pump();

      expect(hasFocusRing(tester), isTrue);
      expect(seen.last, contains(WidgetState.focused));
    });

    testWidgets('AC-R5 shows no focus ring for a touch', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpApp(subject(focusNode: focusNode));
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      focusNode.requestFocus();
      await tester.pump();

      expect(hasFocusRing(tester), isFalse);
    });

    testWidgets('AC-R8 is a button with its label for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(subject(selected: true, expanded: false));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Open')),
        isSemantics(
          label: 'Open',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isSelected: true,
          hasSelectedState: true,
          hasExpandedState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group(PressScale, () {
    double scaleOf(WidgetTester tester) => tester
        .widget<Transform>(
          find.descendant(
            of: find.byType(PressScale),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .entry(0, 0);

    Widget subject({required bool pressed}) => PressScale(
      pressed: pressed,
      scale: 0.9,
      child: const SizedBox.square(dimension: 100),
    );

    testWidgets('AC-M4 shrinks in 100 ms while pressed and comes back on a '
        'spring', (tester) async {
      await tester.pumpApp(subject(pressed: false), reducedMotion: false);

      await tester.pumpApp(subject(pressed: true), reducedMotion: false);
      await tester.pump(AppMotion.standard.fast);

      expect(scaleOf(tester), closeTo(0.9, 0.001));

      await tester.pumpApp(subject(pressed: false), reducedMotion: false);
      await tester.pump(const Duration(milliseconds: 16));
      final onTheWay = scaleOf(tester);
      await tester.pumpAndSettle();

      expect(onTheWay, inExclusiveRange(0.9, 1));
      expect(scaleOf(tester), closeTo(1, 0.001));
    });

    testWidgets('AC-M5 does not move under reduced motion', (tester) async {
      await tester.pumpApp(subject(pressed: false));

      await tester.pumpApp(subject(pressed: true));
      await tester.pump(AppMotion.standard.fast);

      expect(scaleOf(tester), equals(1));
      expect(await tester.comesToRest(), isTrue);
    });

    testWidgets('keeps still while nothing changes', (tester) async {
      await tester.pumpApp(subject(pressed: false), reducedMotion: false);

      await tester.pumpApp(subject(pressed: false), reducedMotion: false);

      expect(await tester.comesToRest(), isTrue);
    });
  });
}

/// An icon-only control whose overlay is open and holds a control of 16.
class _OpenIconOnly extends StatefulWidget {
  const new();

  @override
  State<_OpenIconOnly> createState() => _OpenIconOnlyState();
}

class _OpenIconOnlyState extends State<_OpenIconOnly> {
  final _portal = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: (context) => Center(
      child: Pressable(
        onPressed: () {},
        semanticLabel: 'Inside',
        builder: (context, states) => Center(
          child: ColoredBox(
            color: AppColors.light.ink,
            child: const SizedBox.square(dimension: 16),
          ),
        ),
      ),
    ),
    child: Pressable(
      onPressed: () {},
      semanticLabel: 'Icon',
      builder: (context, states) => const SizedBox.square(dimension: 48),
    ),
  );
}
