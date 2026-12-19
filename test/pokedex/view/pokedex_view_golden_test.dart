import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/previews/pokedex_view_preview.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/screen_goldens.dart';

void main() => pokedexViewGoldens(GoldenVariant.ci);

/// One sheet of every state of the list per screen and theme, drawn from
/// its previews, each one showing what makes it that state.
void pokedexViewGoldens(GoldenVariant variant) => screenGoldens(variant, () {
  for (final (screen, size) in screens) {
    for (final (theme, data) in goldenThemes) {
      unawaited(
        goldenTest(
          'AC-E4 every state of the list looks as approved on $screen, in '
          'the $theme theme',
          fileName: goldenFile('pokedex_view', size, theme),
          pumpBeforeTest: (tester) async {
            await settleScreens(tester);
            await _showFoot(tester);
          },
          builder: () => goldenSheet(
            {
              for (final MapEntry(key: name, value: state)
                  in pokedexViewStates.entries)
                name: () => pokedexViewScreen(state, size: size),
            },
            size: size,
            theme: data,
          ),
        ),
      );
    }
  }
});

/// The states that their foot tells apart: the label of the first load,
/// the next page on its way or failed, and the end of the list.
const _byTheirFoot = [
  'loading',
  'next_page_loading',
  'next_page_failed',
  'next_page_needs_connection',
  'list_end',
];

/// Scrolls the list of each state that its foot tells apart to its end,
/// which a short screen leaves under the fold.
Future<void> _showFoot(WidgetTester tester) async {
  for (final name in _byTheirFoot) {
    final list = tester.state<ScrollableState>(
      find
          .descendant(of: goldenScreen(name), matching: find.byType(Scrollable))
          .first,
    );
    list.position.jumpTo(list.position.maxScrollExtent);
  }
  await tester.pump();
}
