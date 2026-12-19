import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/previews/pokedex_view_preview.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';

import '../../helpers/screen_checks.dart';

void main() {
  setUpAll(loadAppFonts);

  group(PokedexView, () {
    for (final MapEntry(key: name, value: state) in pokedexViewStates.entries) {
      for (final (screen, size) in screens) {
        testWidgets('AC-R8 G-U10 the list in the state $name, on $screen, '
            'draws every control at 48 or more and no text under its least '
            'size, in both themes', (tester) async {
          await checkScreen(
            tester,
            () => pokedexViewScreen(state, size: size),
            size,
          );
        });

        testWidgets('AC-R8 the list in the state $name, on $screen, does not '
            'overflow with the text at 200 %', (tester) async {
          await checkScreen(
            tester,
            () => pokedexViewScreen(state, size: size),
            size,
            textScale: 2,
          );
        });
      }
    }
  });
}
