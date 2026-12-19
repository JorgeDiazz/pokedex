import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_scope.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  final statuses = StreamController<ConnectionStatus>.broadcast(sync: true);

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

/// A repository whose every request fails for lack of connection, and
/// whose network attempts reach only who already listens, as the real ones.
class _FakePokemonRepository implements PokemonRepository {
  new(this._now);

  final DateTime Function() _now;
  final attempts = StreamController<NetworkAttempt>.broadcast(sync: true);
  final askedPages = <int>[];

  @override
  Stream<NetworkAttempt> get networkAttempts => attempts.stream;

  @override
  Stream<PokedexListing> watchPokedex() => const Stream.empty();

  @override
  Future<void> ensurePage(int page) async {
    askedPages.add(page);
    attempts.add(
      NetworkAttempt(outcome: NetworkOutcome.noConnection, startedAt: _now()),
    );
    throw const NoConnection();
  }

  @override
  Stream<PokemonDetail?> watchPokemon(int id) => const Stream.empty();

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) =>
      throw UnimplementedError();

  @override
  Future<Uint8List> loadImage(Uri url) => throw UnimplementedError();

  @override
  Future<void> refresh() => throw UnimplementedError();
}

void main() {
  group(AppScope, () {
    late _FakePokemonRepository repository;
    late _FakeConnectionMonitor connectionMonitor;

    setUp(() {
      repository = _FakePokemonRepository(() => DateTime(2000));
      connectionMonitor = _FakeConnectionMonitor();
    });

    Future<void> pumpScope(
      WidgetTester tester, {
      StorageStatus storage = StorageStatus.persistent,
    }) => tester.pumpWidget(
      AppScope(
        dependencies: Dependencies(
          repository: repository,
          connectionMonitor: connectionMonitor,
          now: () => DateTime(2000),
          storage: storage,
        ),
        child: const SizedBox(),
      ),
    );

    T read<T>(WidgetTester tester) =>
        tester.element(find.byType(SizedBox)).read<T>();

    testWidgets('AC-O1 creates the connection Cubit before anything asks '
        'the network', (tester) async {
      await pumpScope(tester);

      expect(repository.attempts.hasListener, isTrue);
      expect(repository.askedPages, isEmpty);
    });

    testWidgets('AC-O1 lets the connection Cubit hear the outcome of the '
        'first request', (tester) async {
      await pumpScope(tester);

      read<PokedexCubit>(tester);
      await tester.pump();

      expect(repository.askedPages, equals([0]));
      expect(
        read<ConnectionCubit>(tester).state,
        equals(ConnectionStatus.offline),
      );
    });

    testWidgets('AC-O10 gives the connection Cubit the clock of the '
        'repository', (tester) async {
      await pumpScope(tester);
      connectionMonitor.statuses
        ..add(ConnectionStatus.offline)
        ..add(ConnectionStatus.online);

      // It began as the network came back, by the clock of the repository:
      // only a Cubit that reads that clock counts its failure.
      repository.attempts.add(
        NetworkAttempt(
          outcome: NetworkOutcome.noConnection,
          startedAt: DateTime(2000),
        ),
      );

      expect(
        read<ConnectionCubit>(tester).state,
        equals(ConnectionStatus.offline),
      );
    });

    testWidgets('AC-L1 asks for the first page when the listing is first '
        'read, and keeps one listing for the whole app', (tester) async {
      await pumpScope(tester);

      final first = read<PokedexCubit>(tester);
      await tester.pump();
      final second = read<PokedexCubit>(tester);

      expect(second, same(first));
      expect(repository.askedPages, equals([0]));
    });

    testWidgets('AC-N5 gives the screens the status of the storage', (
      tester,
    ) async {
      await pumpScope(tester, storage: StorageStatus.temporary);

      expect(read<StorageStatus>(tester), equals(StorageStatus.temporary));
    });

    testWidgets('AC-D1 gives the screens the repository and the monitor '
        'that the detail asks for', (tester) async {
      await pumpScope(tester);

      expect(read<PokemonRepository>(tester), same(repository));
      expect(read<ConnectionMonitor>(tester), same(connectionMonitor));
    });
  });
}
