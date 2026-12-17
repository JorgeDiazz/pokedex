import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/l10n.dart';

void main() {
  group(App, () {
    Future<AppLocalizations> pumpAppIn(
      WidgetTester tester,
      Locale locale,
    ) async {
      tester.platformDispatcher.localesTestValue = [locale];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      // Not const on purpose: a const instance is canonicalized at compile
      // time, so its constructor would never run under coverage.
      // ignore: prefer_const_constructors
      await tester.pumpWidget(App());
      return tester.element(find.byType(PokedexPage)).l10n;
    }

    testWidgets('AC-I1 shows the home in Spanish on a Spanish system', (
      tester,
    ) async {
      final l10n = await pumpAppIn(tester, const Locale('es', 'CO'));

      expect(l10n.localeName, equals('es'));
      expect(find.text(l10n.underConstruction), findsOneWidget);
    });

    testWidgets('AC-I1 shows the home in English on an English system', (
      tester,
    ) async {
      final l10n = await pumpAppIn(tester, const Locale('en', 'US'));

      expect(l10n.localeName, equals('en'));
      expect(find.text(l10n.underConstruction), findsOneWidget);
    });

    testWidgets('AC-I1 falls back to English on an unsupported language', (
      tester,
    ) async {
      final l10n = await pumpAppIn(tester, const Locale('fr', 'FR'));

      expect(l10n.localeName, equals('en'));
    });

    testWidgets('AC-R7 names the app from the translations', (tester) async {
      final l10n = await pumpAppIn(tester, const Locale('es'));

      final title = tester.widget<Title>(find.byType(Title).first);

      expect(title.title, equals(l10n.appTitle));
    });

    testWidgets('AC-U1 follows the system with a light and a dark theme', (
      tester,
    ) async {
      await pumpAppIn(tester, const Locale('en'));

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

      expect(app.theme, equals(AppTheme.light));
      expect(app.darkTheme, equals(AppTheme.dark));
      expect(app.themeMode, equals(ThemeMode.system));
    });
  });
}
