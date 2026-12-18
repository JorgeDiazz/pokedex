import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/l10n.dart';

void main() {
  group(PokedexPage, () {
    const bodies = {'en': 'Under construction', 'es': 'En construcción'};

    test('G-U1 the test knows the text of every supported language', () {
      expect(
        AppLocalizations.supportedLocales.map((it) => it.languageCode),
        unorderedEquals(bodies.keys),
      );
    });

    for (final MapEntry(key: language, value: body) in bodies.entries) {
      testWidgets('G-U1 shows the texts of the translation to $language', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PokedexPage(),
          ),
        );

        expect(find.widgetWithText(AppBar, 'Pokédex'), findsOneWidget);
        expect(find.text(body), findsOneWidget);
      });
    }
  });
}
