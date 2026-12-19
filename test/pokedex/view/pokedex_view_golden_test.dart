import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:pokedex/pokedex/previews/pokedex_view_preview.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/screen_goldens.dart';

void main() => pokedexViewGoldens(GoldenVariant.ci);

/// One sheet of every state of the list per screen and theme, drawn from
/// its previews.
void pokedexViewGoldens(GoldenVariant variant) => screenGoldens(variant, () {
  for (final (screen, size) in screens) {
    for (final (theme, data) in goldenThemes) {
      unawaited(
        goldenTest(
          'AC-E4 every state of the list looks as approved on $screen, in '
          'the $theme theme',
          fileName: goldenFile('pokedex_view', size, theme),
          pumpBeforeTest: settleScreens,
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
