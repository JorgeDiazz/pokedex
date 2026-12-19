import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/previews/pokedex_page_preview.dart';
import 'package:pokedex/app/view/not_found_page.dart';
import 'package:pokedex/app/view/pokedex_page.dart';

import '../../helpers/screen_checks.dart';

void main() {
  setUpAll(loadAppFonts);

  group(PokedexPage, () {
    for (final (selection, selectedId) in [
      ('with nothing selected', null),
      ('with a Pokémon selected', 6),
    ]) {
      for (final (screen, size) in screens) {
        testWidgets('AC-R8 G-U10 the page $selection, on $screen, draws every '
            'control at 48 or more and no text under its least size, in both '
            'themes', (tester) async {
          await checkScreen(
            tester,
            () => pokedexPageScreen(selectedId: selectedId, size: size),
            size,
          );
        });
      }
    }
  });

  group(NotFoundPage, () {
    for (final (screen, size) in screens) {
      testWidgets('AC-R8 G-U10 the page of an address that is no route, on '
          '$screen, draws every control at 48 or more and no text under its '
          'least size, in both themes', (tester) async {
        await checkScreen(tester, () => const NotFoundPage(asked: 'abc'), size);
      });
    }
  });
}
