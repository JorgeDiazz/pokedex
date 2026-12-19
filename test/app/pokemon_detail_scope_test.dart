import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/pokemon_detail_scope.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

/// A repository that keeps which details were asked for, and with which
/// cancellation signal.
class _FakePokemonRepository implements PokemonRepository {
  final asked = <(int, CancellationSignal?)>[];

  @override
  Stream<PokemonDetail?> watchPokemon(int id) => const Stream.empty();

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) {
    asked.add((id, cancellation));
    return Completer<void>().future;
  }

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  Stream<PokedexListing> watchPokedex() => const Stream.empty();

  @override
  Future<void> ensurePage(int page) => throw UnimplementedError();

  @override
  Future<Uint8List> loadImage(Uri url) => throw UnimplementedError();

  @override
  Future<void> refresh() => throw UnimplementedError();
}

void main() {
  group(PokemonDetailScope, () {
    late _FakePokemonRepository repository;

    setUp(() => repository = _FakePokemonRepository());

    Future<void> pumpScope(WidgetTester tester, int id) => tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PokemonRepository>.value(value: repository),
          RepositoryProvider<ConnectionMonitor>.value(
            value: _FakeConnectionMonitor(),
          ),
        ],
        child: PokemonDetailScope(id: id, child: const SizedBox()),
      ),
    );

    PokemonDetailCubit cubit(WidgetTester tester) =>
        tester.element(find.byType(SizedBox)).read<PokemonDetailCubit>();

    testWidgets('AC-D1 gives the detail a Cubit of its own that asks for '
        'that Pokémon', (tester) async {
      await pumpScope(tester, 25);

      expect(cubit(tester).state.id, equals(25));
      expect(repository.asked.map((it) => it.$1), equals([25]));
    });

    testWidgets('AC-N1 closes the Cubit of a detail that is left, which '
        'abandons its request', (tester) async {
      await pumpScope(tester, 25);
      final left = cubit(tester);

      await pumpScope(tester, 26);

      expect(left.isClosed, isTrue);
      expect(repository.asked.first.$2?.isCancelled, isTrue);
      expect(cubit(tester).state.id, equals(26));
    });
  });
}
