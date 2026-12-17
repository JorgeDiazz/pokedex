import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/l10n.dart';

void main() {
  group(PokedexPage, () {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('G-U1 takes its title from the translations in $locale', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PokedexPage(),
          ),
        );
        final l10n = tester.element(find.byType(PokedexPage)).l10n;

        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(l10n.appTitle),
          ),
          findsOneWidget,
        );
      });
    }
  });
}
