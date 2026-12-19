import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/previews/pokedex_page_preview.dart';
import 'package:pokedex/app/view/not_found_page.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/preview_localizations.dart';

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

        testWidgets('AC-R8 the page $selection, on $screen, does not overflow '
            'nor cross the artwork with the text at 200 %', (tester) async {
          await checkScreen(
            tester,
            () => pokedexPageScreen(selectedId: selectedId, size: size),
            size,
            textScale: 2,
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

    testWidgets('AC-D3 the page of an address that is no route shows its way '
        'back to the list whole, without scrolling, on a phone on its side', (
      tester,
    ) async {
      const phoneOnItsSide = Size(844, 390);
      final localizations = previewLocalizations();
      tester.view
        ..physicalSize = phoneOnItsSide
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: localizations.locale,
          localizationsDelegates: localizations.localizationsDelegates,
          supportedLocales: localizations.supportedLocales,
          home: const NotFoundPage(asked: 'abc'),
        ),
      );

      expect(
        tester.getRect(find.byType(AppButton)).bottom,
        lessThanOrEqualTo(phoneOnItsSide.height),
      );
    });
  });
}
