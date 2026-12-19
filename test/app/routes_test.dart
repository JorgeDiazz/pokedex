import 'dart:async';
import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/not_found_page.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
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
  Stream<PokemonDetail?> watchPokemon(int id) => const Stream.empty();

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) =>
      Completer<void>().future;

  @override
  Future<Uint8List> loadImage(Uri url) => Completer<Uint8List>().future;

  @override
  Future<void> refresh() => Completer<void>().future;

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();
}

void main() {
  group('routes', () {
    Future<void> pumpApp(WidgetTester tester, {String location = '/'}) async {
      tester.platformDispatcher
        ..defaultRouteNameTestValue = location
        ..localesTestValue = [const Locale('en')]
        ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
          disableAnimations: true,
        );
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        App(
          dependencies: Dependencies(
            repository: _FakePokemonRepository(),
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
          ),
        ),
      );
      await tester.pump();
    }

    PokedexPage page(WidgetTester tester) =>
        tester.widget<PokedexPage>(find.byType(PokedexPage));

    BuildContext context(WidgetTester tester) =>
        tester.element(find.byType(Title).last);

    String location(WidgetTester tester) =>
        GoRouter.of(context(tester)).state.uri.path;

    testWidgets('0006 the app opens on / with no Pokémon selected', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets('AC-D4 a deep link to /pokemon/25 builds the detail of that '
        'Pokémon, without the list first', (tester) async {
      await pumpApp(tester, location: '/pokemon/25');

      expect(location(tester), equals('/pokemon/25'));
      expect(page(tester).selectedId, equals(25));
      expect(
        tester
            .element(find.byType(PokemonDetailView))
            .read<PokemonDetailCubit>()
            .state
            .id,
        equals(25),
      );
    });

    testWidgets('AC-D4 $PokemonRoute changes the URL to /pokemon/{id}', (
      tester,
    ) async {
      await pumpApp(tester);

      const PokemonRoute(id: 10001).go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/pokemon/10001'));
      expect(page(tester).selectedId, equals(10001));
    });

    testWidgets('0006 $PokedexRoute goes to / and clears the selection', (
      tester,
    ) async {
      await pumpApp(tester);
      const PokemonRoute(id: 25).go(context(tester));
      await tester.pumpAndSettle();

      const PokedexRoute().go(context(tester));
      await tester.pumpAndSettle();

      expect(location(tester), equals('/'));
      expect(page(tester).selectedId, isNull);
    });

    testWidgets('0006 going from one route to the other keeps the page and '
        'the list', (tester) async {
      await pumpApp(tester);
      final pageState = tester.state(find.byType(PokedexPage));
      final listState = tester.state(find.byType(PokedexView));

      const PokemonRoute(id: 25).go(context(tester));
      await tester.pumpAndSettle();

      expect(page(tester).selectedId, equals(25));
      expect(tester.state(find.byType(PokedexPage)), same(pageState));
      expect(
        tester.state(find.byType(PokedexView, skipOffstage: false)),
        same(listState),
      );
    });

    testWidgets('AC-D3 an address that is no route shows the number that '
        'was asked, as it was written', (tester) async {
      await pumpApp(tester, location: '/pokemon/abc');

      expect(find.text('#abc'), findsOneWidget);
    });

    testWidgets('AC-D3 a negative number shows as it was asked, not padded', (
      tester,
    ) async {
      await pumpApp(tester, location: '/pokemon/-1');

      expect(find.text('#-1'), findsWidgets);
      expect(find.text('#00-1'), findsNothing);
    });

    testWidgets('0006 an address that is no route shows the state of a '
        'Pokémon that does not exist, with the way back to the list', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpApp(tester, location: '/pokemon/abc');

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.text(l10n.notFoundTitle.toUpperCase()), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is AppButton && widget.label == l10n.backToList,
        ),
      );
      await tester.pumpAndSettle();

      expect(location(tester), equals('/'));
      expect(find.byType(PokedexPage), findsOneWidget);
    });
  });
}
