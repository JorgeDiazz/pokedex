import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

List<Duration> _durations(AppMotion motion) => [
  motion.fast,
  motion.quick,
  motion.base,
  motion.emphasis,
  motion.slow,
  motion.pulse,
  motion.rowStagger,
  motion.blockStagger,
  motion.statStagger,
];

Future<AppMotion> _motionUnder(
  WidgetTester tester, {
  bool disableAnimations = false,
  bool reduceMotion = false,
}) async {
  late AppMotion motion;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        disableAnimations: disableAnimations,
        reduceMotion: reduceMotion,
      ),
      child: Builder(
        builder: (context) {
          motion = AppMotion.of(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return motion;
}

void main() {
  group(AppMotion, () {
    test('AC-M4 the durations are the ones of the motion tokens', () {
      expect(
        _durations(AppMotion.standard).map((it) => it.inMilliseconds),
        equals([100, 150, 250, 400, 600, 900, 30, 60, 40]),
      );
    });

    for (final motion in AppMotion.values) {
      test('AC-M4 no duration of ${motion.name} is longer than 900 ms', () {
        expect(AppMotion.longest, equals(const Duration(milliseconds: 900)));
        expect(
          _durations(motion),
          everyElement(lessThanOrEqualTo(AppMotion.longest)),
        );
      });
    }

    test('AC-M4 the staggered sequences end within 900 ms', () {
      const motion = AppMotion.standard;
      final rows =
          motion.rowStagger * (AppMotion.rowStaggerCap - 1) + motion.base;
      final stats = motion.statStagger * 6 + AppSprings.settleDuration;
      final count = motion.statStagger * 6 + motion.slow;
      final blocks = motion.blockStagger * 3 + motion.base;

      expect([
        rows,
        stats,
        count,
        blocks,
        AppMotion.shake,
      ], everyElement(lessThanOrEqualTo(AppMotion.longest)));
    });

    testWidgets('AC-M5 keeps full motion when the system asks for nothing', (
      tester,
    ) async {
      final motion = await _motionUnder(tester);

      expect(motion, equals(AppMotion.standard));
      expect(motion.reduced, isFalse);
    });

    testWidgets('AC-M5 reduces the motion when Android removes animations', (
      tester,
    ) async {
      final motion = await _motionUnder(tester, disableAnimations: true);

      expect(motion, equals(AppMotion.lessMotion));
      expect(motion.reduced, isTrue);
    });

    testWidgets('AC-M5 reduces the motion when iOS reduces motion', (
      tester,
    ) async {
      final motion = await _motionUnder(tester, reduceMotion: true);

      expect(motion, equals(AppMotion.lessMotion));
    });

    testWidgets('AC-M5 reduces the motion when the Web sets both flags', (
      tester,
    ) async {
      final motion = await _motionUnder(
        tester,
        disableAnimations: true,
        reduceMotion: true,
      );

      expect(motion, equals(AppMotion.lessMotion));
    });

    test('AC-M5 with less motion an entrance is the fade of 150 ms', () {
      const motion = AppMotion.lessMotion;
      const fade = Duration(milliseconds: 150);

      expect(motion.quick, equals(fade));
      expect(motion.base, equals(fade));
      expect(motion.emphasis, equals(fade));
    });

    test('AC-M5 with less motion nothing is staggered, drawn over time or '
        'pulsing', () {
      const motion = AppMotion.lessMotion;

      expect([
        motion.rowStagger,
        motion.blockStagger,
        motion.statStagger,
        motion.slow,
        motion.pulse,
      ], everyElement(equals(Duration.zero)));
    });

    test('AC-M3 at most eight rows enter one after another', () {
      expect(AppMotion.rowStaggerCap, equals(8));
    });
  });

  group(AppCurves, () {
    test('AC-M4 the curves are the ones of the design', () {
      expect(AppCurves.enter, equals(const Cubic(0.05, 0.7, 0.1, 1)));
      expect(AppCurves.exit, equals(const Cubic(0.3, 0, 0.8, 0.15)));
      expect(AppCurves.move, equals(const Cubic(0.2, 0, 0, 1)));
      expect(AppCurves.pop, equals(Curves.easeOutBack));
      expect(AppCurves.pulse, equals(Curves.easeInOut));
      expect(AppCurves.count, equals(Curves.easeOutCubic));
      expect(AppCurves.press, equals(Curves.easeOut));
      expect(AppCurves.fade, equals(Curves.linear));
    });
  });

  group(AppSprings, () {
    test('AC-M4 the springs are the ones of the design', () {
      expect(AppSprings.press.stiffness, equals(1400));
      expect(AppSprings.press.damping, closeTo(67.3, 0.1));
      expect(AppSprings.settle.stiffness, equals(380));
      expect(AppSprings.settle.damping, closeTo(31.2, 0.1));
    });

    test('AC-M4 the settle curve goes from 0 to 1', () {
      expect(AppSprings.settleCurve.transform(0), equals(0));
      expect(AppSprings.settleCurve.transform(1), equals(1));
    });

    test('AC-M4 the settle curve goes a little past its end, as a spring '
        'does, and is at rest when its time is up', () {
      final samples = [
        for (var step = 1; step < 100; step++)
          AppSprings.settleCurve.transform(step / 100),
      ];
      final peak = samples.reduce((a, b) => a > b ? a : b);

      expect(peak, inExclusiveRange(1, 1.05));
      expect(samples.last, closeTo(1, 0.002));
    });
  });
}
