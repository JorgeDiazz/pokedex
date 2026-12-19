import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

/// A repository with nothing saved whose requests never end: the screens
/// stay in their first state.
class _FakePokemonRepository implements PokemonRepository {
  @override
  Stream<PokedexListing> watchPokedex() => const Stream.empty();

  @override
  Future<void> ensurePage(int page) => Completer<void>().future;

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group(App, () {
    Future<void> pumpApp(WidgetTester tester, {Locale? locale}) async {
      if (locale != null) {
        tester.platformDispatcher.localesTestValue = [locale];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      }
      // Wide, so that the home shows the cover next to the list.
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        App(
          dependencies: Dependencies(
            repository: _FakePokemonRepository(),
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
          ),
        ),
      );
    }

    testWidgets('AC-I1 shows the home in Spanish on a Spanish system', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('es', 'CO'));

      expect(find.text('ELIGE UN POKÉMON'), findsOneWidget);
    });

    testWidgets('AC-I1 shows the home in English on an English system', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('en', 'US'));

      expect(find.text('CHOOSE A POKÉMON'), findsOneWidget);
    });

    testWidgets('AC-I1 falls back to English on an unsupported language', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('fr', 'FR'));

      expect(find.text('CHOOSE A POKÉMON'), findsOneWidget);
    });

    testWidgets('AC-N5 tells over the app that nothing is kept while the '
        'storage is temporary', (tester) async {
      await tester.pumpWidget(
        App(
          dependencies: Dependencies(
            repository: _FakePokemonRepository(),
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
            storage: StorageStatus.temporary,
          ),
        ),
      );

      expect(
        find.text(lookupAppLocalizations(const Locale('en')).storageTemporary),
        findsOneWidget,
      );
    });

    testWidgets('AC-N5 draws the notices with the text of the theme, inside '
        'a Material', (tester) async {
      await tester.pumpWidget(
        App(
          dependencies: Dependencies(
            repository: _FakePokemonRepository(),
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
            storage: StorageStatus.temporary,
          ),
        ),
      );

      // Without one, Flutter draws the text with the yellow underline that
      // marks a missing Material.
      expect(
        find.ancestor(
          of: find.text(
            lookupAppLocalizations(const Locale('en')).storageTemporary,
          ),
          matching: find.byType(Material),
        ),
        findsWidgets,
      );
    });

    testWidgets('AC-R7 titles the browser tab with the name of the app', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('es'));

      final title = tester.widget<Title>(find.byType(Title).first);

      expect(title.title, equals('Pokédex'));
    });

    testWidgets('AC-U1 follows the system with a light and a dark theme', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('en'));

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

      expect(app.theme, equals(AppTheme.light));
      expect(app.darkTheme, equals(AppTheme.dark));
      expect(app.themeMode, equals(ThemeMode.system));
    });
  });
}
