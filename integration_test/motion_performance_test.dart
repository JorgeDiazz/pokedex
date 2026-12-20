import 'package:app_ui/app_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';

import 'helpers/driving.dart';
import 'helpers/fake_network.dart';

/// The rows of one page of the list.
const _pageSize = 20;

/// The longest that building or painting one frame may take at the 90th
/// percentile (AC-M6, decision 0010).
const _budget = Duration(milliseconds: 8);

/// The longest that one frame may take before it is a dropped frame, at
/// 60 frames a second: what `FrameTimingSummarizer` counts as missed.
const _frame = Duration(milliseconds: 16);

/// The build and the raster times of the frames of one moment, as
/// `watchPerformance` reports them.
extension type const _Frames(Map<String, dynamic> summary) {
  List<int> get _build => (summary['frame_build_times'] as List).cast();
  List<int> get _raster => (summary['frame_rasterizer_times'] as List).cast();

  int get count => _build.length;

  Duration build(double percentile) => _percentile(_build, percentile);

  Duration raster(double percentile) => _percentile(_raster, percentile);

  /// The build and the raster times, in milliseconds, of the frames that
  /// took longer than [_frame] to build or to paint.
  List<(int, double, double)> get _late => [
    for (final (index, build) in _build.indexed)
      if (build > _frame.inMicroseconds ||
          _raster[index] > _frame.inMicroseconds)
        (index, build / 1000, _raster[index] / 1000),
  ];

  int get dropped => _late.length;

  /// The time below which [percentile] of the frames fall, picked as
  /// `FrameTimingSummarizer` picks its own.
  static Duration _percentile(List<int> micros, double percentile) {
    final sorted = [...micros]..sort();
    return Duration(
      microseconds: sorted[((sorted.length - 1) * percentile).round()],
    );
  }

  String describe(String moment) {
    String times(Duration Function(double) of) =>
        [0.5, 0.9, 0.99].map((p) => of(p).inMicroseconds / 1000).join(' / ');
    final late = [
      for (final (index, build, raster) in _late) '#$index $build/$raster',
    ];
    return 'AC-M6 $moment: $count frames, build p50/p90/p99 '
        '${times(build)} ms, raster ${times(raster)} ms, dropped $dropped '
        '${late.join(' ')}';
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    // Frames come when the app asks for them, as on a device, and never
    // because the test pumps.
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.benchmarkLive;

  /// Measures the frames of [action] under [moment], and says what they
  /// took.
  Future<_Frames> measure(String moment, Future<void> Function() action) async {
    await binding.watchPerformance(action, reportKey: moment);
    final frames = _Frames(binding.reportData![moment] as Map<String, dynamic>);
    debugPrint(frames.describe(moment));
    return frames;
  }

  group(App, () {
    testWidgets('AC-M6 builds and paints a frame in 8 ms or less at the 90th '
        'percentile while it pages, opens and closes a detail and changes '
        'the selection, and drops no frame in the flight', (tester) async {
      expect(
        kProfileMode,
        isTrue,
        reason: 'Measure a profile build: flutter drive --profile',
      );
      final network = FakeNetwork();

      await measure('entrance', () async {
        await tester.launchApp(network);
        await tester.waitFor(tester.row(1));
        await tester.settle();
      });

      final pages = await measure('three pages', () async {
        await tester.scrollListTo(tester.row(3 * _pageSize + 1));
        await tester.settle();
      });

      const opened = 3 * _pageSize + 1;
      final flights = await measure(
        'open and close a detail 5 times',
        () async {
          for (var time = 0; time < 5; time++) {
            await tester.tap(tester.row(opened));
            await tester.waitFor(find.byType(StatBar), findsNWidgets(6));
            await tester.settle();
            await tester.goBack();
            await tester.settle();
          }
        },
      );

      await tester.tap(tester.row(opened));
      await tester.waitFor(find.byType(StatBar), findsNWidgets(6));
      await tester.settle();
      // With two panes the list stays in sight next to the detail.
      final twoPanes = tester.any(find.byType(PokedexView));
      final selections = !twoPanes
          ? null
          : await measure('change the selection 10 times', () async {
              for (var id = opened + 1; id <= opened + 10; id++) {
                // However many rows the window shows, the next one is in
                // sight before it is tapped.
                await tester.scrollListTo(tester.row(id));
                await tester.tap(tester.row(id));
                await tester.waitFor(find.byType(StatBar), findsNWidgets(6));
                await tester.settle();
              }
            });

      await measure('switch bars and radar', () async {
        await tester.tapInDetail(tester.control(tester.l10n.statsRadar));
        await tester.waitFor(find.byType(StatRadar), findsOneWidget);
        await tester.settle();
        await tester.tapInDetail(tester.control(tester.l10n.statsBars));
        await tester.waitFor(find.byType(StatRadar), findsNothing);
        await tester.settle();
      });

      for (final frames in [pages, flights, ?selections]) {
        expect(frames.build(0.9), lessThanOrEqualTo(_budget));
        expect(frames.raster(0.9), lessThanOrEqualTo(_budget));
      }
      expect(flights.dropped, isZero);
      expect(selections?.dropped ?? 0, isZero);
    });
  });
}
