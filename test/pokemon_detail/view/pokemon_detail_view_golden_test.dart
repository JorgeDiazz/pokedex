import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/screen_goldens.dart';

void main() => pokemonDetailViewGoldens(GoldenVariant.ci);

/// One sheet of every state of the detail per screen and theme, drawn from
/// its previews: the loaded one with its header, and its stats in sight as
/// bars and as a radar with the explanation of its scale open.
void pokemonDetailViewGoldens(GoldenVariant variant) => screenGoldens(
  variant,
  () {
    for (final (screen, size) in screens) {
      for (final (theme, data) in goldenThemes) {
        unawaited(
          goldenTest(
            'AC-E4 every state of the detail looks as approved on $screen, '
            'in the $theme theme',
            fileName: goldenFile('pokemon_detail_view', size, theme),
            pumpBeforeTest: (tester) async {
              await settleScreens(tester);
              await _showStats(tester);
            },
            builder: () => goldenSheet(
              {
                for (final MapEntry(key: name, value: (state, :radar))
                    in pokemonDetailViewStates.entries) ...{
                  name: () =>
                      pokemonDetailViewScreen(state, size: size, radar: radar),
                  // The loaded detail keeps its header in sight, and a frame
                  // of its own shows its stats.
                  if (name == 'detail')
                    'detail_bars': () =>
                        pokemonDetailViewScreen(state, size: size),
                },
              },
              size: size,
              theme: data,
            ),
          ),
        );
      }
    }
  },
);

/// Brings the stats of the two frames that show them to the middle of
/// their screen, which a phone shows under the fold, and opens the
/// explanation of the radar.
Future<void> _showStats(WidgetTester tester) async {
  for (final name in ['detail_bars', 'detail_radar']) {
    // The bars or the radar, with their total.
    final stats = find
        .ancestor(
          of: find.descendant(
            of: goldenScreen(name),
            matching: find.byType(StatTotal),
          ),
          matching: find.byType(Column),
        )
        .first;
    await Scrollable.ensureVisible(tester.element(stats), alignment: 0.5);
  }
  await tester.pump();
  await tester.tap(
    find.descendant(
      of: goldenScreen('detail_radar'),
      matching: find.byType(InfoTip),
    ),
  );
  // The first frame starts the entrance of the explanation; the next one
  // finds it at its end.
  await tester.pump();
  await tester.pump(AppMotion.longest);
}
