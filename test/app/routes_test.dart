import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/pokedex_page.dart';

void main() {
  group('routes', () {
    PokedexPage page(WidgetTester tester) =>
        tester.widget<PokedexPage>(find.byType(PokedexPage));

    BuildContext context(WidgetTester tester) =>
        tester.element(find.byType(PokedexPage));

    String location(WidgetTester tester) =>
        GoRouter.of(context(tester)).state.uri.path;

    testWidgets('AC-L1 the app opens on the Pokédex with no selection', (
      tester,
    ) async {
      await tester.pumpWidget(const App());

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets('AC-D4 opening /pokemon/25 directly selects that Pokémon', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/pokemon/25';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

      await tester.pumpWidget(const App());

      expect(location(tester), equals('/pokemon/25'));
      expect(page(tester).selectedId, equals(25));
    });

    testWidgets('AC-D4 $PokemonRoute changes the URL to /pokemon/{id}', (
      tester,
    ) async {
      await tester.pumpWidget(const App());

      const PokemonRoute(id: 10001).go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/pokemon/10001'));
      expect(page(tester).selectedId, equals(10001));
    });

    testWidgets('AC-D5 $PokedexRoute goes back to / and clears the selection', (
      tester,
    ) async {
      await tester.pumpWidget(const App());
      const PokemonRoute(id: 25).go(context(tester));
      await tester.pumpAndSettle();

      const PokedexRoute().go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets(
      'AC-R3 going from one route to the other keeps the page state',
      (tester) async {
        await tester.pumpWidget(const App());
        final before = tester.state<ScaffoldState>(find.byType(Scaffold));

        const PokemonRoute(id: 25).go(context(tester));
        await tester.pumpAndSettle();

        expect(page(tester).selectedId, equals(25));
        expect(
          tester.state<ScaffoldState>(find.byType(Scaffold)),
          same(before),
        );
      },
    );
  });
}
