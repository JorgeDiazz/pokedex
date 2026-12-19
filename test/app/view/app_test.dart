import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

/// A repository that nothing in these tests asks for anything.
class _FakePokemonRepository implements PokemonRepository {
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

      expect(find.text('En construcción'), findsOneWidget);
    });

    testWidgets('AC-I1 shows the home in English on an English system', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('en', 'US'));

      expect(find.text('Under construction'), findsOneWidget);
    });

    testWidgets('AC-I1 falls back to English on an unsupported language', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('fr', 'FR'));

      expect(find.text('Under construction'), findsOneWidget);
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
