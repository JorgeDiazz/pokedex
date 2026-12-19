import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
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
  group('routes', () {
    final app = App(
      dependencies: Dependencies(
        repository: _FakePokemonRepository(),
        connectionMonitor: _FakeConnectionMonitor(),
        now: DateTime.now,
      ),
    );

    PokedexPage page(WidgetTester tester) =>
        tester.widget<PokedexPage>(find.byType(PokedexPage));

    BuildContext context(WidgetTester tester) =>
        tester.element(find.byType(PokedexPage));

    String location(WidgetTester tester) =>
        GoRouter.of(context(tester)).state.uri.path;

    testWidgets('0006 the app opens on / with no Pokémon selected', (
      tester,
    ) async {
      await tester.pumpWidget(app);

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets('AC-D4 opening /pokemon/25 directly selects that Pokémon', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/pokemon/25';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

      await tester.pumpWidget(app);

      expect(location(tester), equals('/pokemon/25'));
      expect(page(tester).selectedId, equals(25));
    });

    testWidgets('AC-D4 $PokemonRoute changes the URL to /pokemon/{id}', (
      tester,
    ) async {
      await tester.pumpWidget(app);

      const PokemonRoute(id: 10001).go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/pokemon/10001'));
      expect(page(tester).selectedId, equals(10001));
    });

    testWidgets('0006 $PokedexRoute goes to / and clears the selection', (
      tester,
    ) async {
      await tester.pumpWidget(app);
      const PokemonRoute(id: 25).go(context(tester));
      await tester.pumpAndSettle();

      const PokedexRoute().go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets('0006 going from one route to the other keeps the page state', (
      tester,
    ) async {
      await tester.pumpWidget(app);
      final before = tester.state<ScaffoldState>(find.byType(Scaffold));

      const PokemonRoute(id: 25).go(context(tester));
      await tester.pumpAndSettle();

      expect(page(tester).selectedId, equals(25));
      expect(tester.state<ScaffoldState>(find.byType(Scaffold)), same(before));
    });
  });
}
