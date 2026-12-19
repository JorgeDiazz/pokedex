import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';

import '../../helpers/screen_checks.dart';

void main() {
  setUpAll(loadAppFonts);

  group(PokemonDetailView, () {
    for (final MapEntry(key: name, value: (state, :radar))
        in pokemonDetailViewStates.entries) {
      for (final (screen, size) in screens) {
        testWidgets('AC-R8 G-U10 the detail in the state $name, on $screen, '
            'draws every control at 48 or more, no text under its least '
            'size and nothing on the artwork, in both themes', (tester) async {
          await checkScreen(
            tester,
            () => pokemonDetailViewScreen(state, size: size, radar: radar),
            size,
          );
        });

        testWidgets('AC-R8 the detail in the state $name, on $screen, does not '
            'overflow, keeps the labels of the radar apart and draws nothing '
            'on the artwork with the text at 200 %', (tester) async {
          await checkScreen(
            tester,
            () => pokemonDetailViewScreen(state, size: size, radar: radar),
            size,
            textScale: 2,
          );
        });
      }
    }
  });
}
