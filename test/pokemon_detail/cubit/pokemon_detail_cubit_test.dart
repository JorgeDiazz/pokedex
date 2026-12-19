import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../architecture/rules.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  /// What the system reports to whoever starts listening, before `listen`
  /// returns, as a system that already knows its status. Nothing while it
  /// is `null`.
  ConnectionStatus? current;

  /// What the system reports afterwards, delivered as it is added.
  late final StreamController<ConnectionStatus> statuses =
      StreamController.broadcast(
        sync: true,
        onListen: () {
          if (current case final status?) statuses.add(status);
        },
      );

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

class _FakePokemonRepository implements PokemonRepository {
  final details = StreamController<PokemonDetail?>(sync: true);

  /// The ids whose detail was listened to, in the order of the calls.
  final watchedIds = <int>[];

  /// The ids whose detail was asked for, in the order of the calls.
  final ensuredIds = <int>[];

  /// The cancellation signal that each request received.
  final cancellations = <CancellationSignal?>[];

  /// What the request of a detail does. It answers at once until a test
  /// replaces it.
  Future<void> Function() onEnsurePokemon = () async {};

  @override
  Stream<PokemonDetail?> watchPokemon(int id) {
    watchedIds.add(id);
    return details.stream;
  }

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) {
    ensuredIds.add(id);
    cancellations.add(cancellation);
    return onEnsurePokemon();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _id = 25;

/// The row of the listing that the detail is opened from.
final _row = PokedexEntry(
  id: _id,
  name: 'pikachu',
  spriteUrl: Uri.parse('https://sprites.test/pokemon/25.png'),
  types: const [],
);

/// The detail of the Pokémon as the database holds it.
PokemonDetail _detail({double weightKilograms = 6}) => PokemonDetail(
  id: _id,
  name: 'pikachu',
  spriteUrl: Uri.parse('https://sprites.test/pokemon/25.png'),
  artworkUrl: Uri.parse('https://sprites.test/artwork/25.png'),
  types: const [PokemonType.electric],
  heightMeters: 0.4,
  weightKilograms: weightKilograms,
  abilities: const [
    PokemonAbility(name: 'static', isHidden: false),
    PokemonAbility(name: 'lightning-rod', isHidden: true),
  ],
  stats: const PokemonStats(
    hp: 35,
    attack: 55,
    defense: 40,
    specialAttack: 50,
    specialDefense: 50,
    speed: 90,
  ),
);

const _loading = PokemonDetailLoading(id: _id);

void main() {
  group(PokemonDetailCubit, () {
    late _FakeConnectionMonitor monitor;
    late _FakePokemonRepository repository;

    setUp(() {
      monitor = _FakeConnectionMonitor();
      repository = _FakePokemonRepository();
    });

    PokemonDetailCubit buildCubit({PokedexEntry? entry}) => PokemonDetailCubit(
      id: _id,
      repository: repository,
      connectionMonitor: monitor,
      entry: entry,
    );

    /// Makes the requests of the detail wait for the completer that it
    /// returns.
    Completer<void> holdDetail() {
      final request = Completer<void>();
      repository.onEnsurePokemon = () => request.future;
      return request;
    }

    /// Makes the requests of the detail fail with [error].
    void failDetail(Object error) =>
        repository.onEnsurePokemon = () => Future.error(error);

    /// Makes the requests of the detail answer at once again.
    void answerDetail() => repository.onEnsurePokemon = () async {};

    /// Makes the next request of the detail fail with [error], and the ones
    /// after it answer at once.
    void failDetailOnce(Object error) => repository.onEnsurePokemon = () {
      answerDetail();
      return Future.error(error);
    };

    group('constructor', () {
      test('AC-D7 starts loading with only the number on a direct link', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state, equals(_loading));
      });

      test('AC-D7 starts loading with the row it was opened from', () {
        final cubit = buildCubit(entry: _row);
        addTearDown(cubit.close);

        expect(cubit.state, equals(PokemonDetailLoading(id: _id, entry: _row)));
      });

      test('AC-S1 asks for nothing until it is opened', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(repository.watchedIds, isEmpty);
        expect(repository.ensuredIds, isEmpty);
      });

      test('AC-S2 imports only package:bloc, equatable and the domain', () {
        final sources = sourcesIn(Directory.current, [
          'lib/pokemon_detail/cubit',
        ]);

        expect(sources, isNotEmpty);
        expect(importsOutside(sources, cubitImports), isEmpty);
      });
    });

    group('open', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D2 is loading while the detail is on its way',
        setUp: holdDetail,
        build: buildCubit,
        act: (cubit) {
          unawaited(cubit.open());
          repository.details.add(null);
        },
        expect: () => const <PokemonDetailState>[],
        verify: (cubit) {
          expect(cubit.state, equals(_loading));
          expect(repository.watchedIds, equals([_id]));
          expect(repository.ensuredIds, equals([_id]));
        },
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D1 shows the detail when the stream delivers it',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details
            ..add(null)
            ..add(_detail());
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D7 shows a saved detail with the first event, before its '
        'request ends',
        setUp: holdDetail,
        build: buildCubit,
        act: (cubit) {
          unawaited(cubit.open());
          repository.details.add(_detail());
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D7 keeps the row it was opened from next to the detail',
        build: () => buildCubit(entry: _row),
        act: (cubit) async {
          await cubit.open();
          repository.details.add(_detail());
        },
        expect: () => [
          PokemonDetailLoaded(id: _id, detail: _detail(), entry: _row),
        ],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O2 shows a detail that was saved before although the system '
        'reports no network',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          repository.details.add(_detail());
          await cubit.open();
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D3 says that no Pokémon has that id',
        setUp: () => failDetail(const NotFound()),
        build: buildCubit,
        act: (cubit) => cubit.open(),
        expect: () => const [PokemonDetailNotFound(id: _id)],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O3 says that a detail that is not saved needs a connection',
        setUp: () => failDetail(const NoConnection()),
        build: buildCubit,
        act: (cubit) => cubit.open(),
        expect: () => const [PokemonDetailOffline(id: _id)],
      );

      for (final failure in const <PokedexFailure>[
        RequestTimeout(),
        ServerError(),
        UnexpectedResponse(),
      ]) {
        blocTest<PokemonDetailCubit, PokemonDetailState>(
          'AC-D2 shows why the detail failed after a ${failure.runtimeType}',
          setUp: () => failDetail(failure),
          build: buildCubit,
          act: (cubit) => cubit.open(),
          expect: () => [PokemonDetailFailure(id: _id, failure: failure)],
        );
      }

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D7 keeps the row it was opened from when the detail fails',
        setUp: () => failDetail(const NoConnection()),
        build: () => buildCubit(entry: _row),
        act: (cubit) => cubit.open(),
        expect: () => [PokemonDetailOffline(id: _id, entry: _row)],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O6 keeps showing the saved detail when a request fails',
        build: buildCubit,
        act: (cubit) async {
          final request = holdDetail();
          final opened = cubit.open();
          repository.details.add(_detail());
          request.completeError(const ServerError());
          await opened;
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O6 follows the detail that a revalidation replaces',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details
            ..add(_detail())
            ..add(_detail(weightKilograms: 6.5));
        },
        expect: () => [
          PokemonDetailLoaded(id: _id, detail: _detail()),
          PokemonDetailLoaded(id: _id, detail: _detail(weightKilograms: 6.5)),
        ],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-N4 asks for the detail although the system reports no network',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await cubit.open();
        },
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );
    });

    group('retry', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D2 asks again, loading until the detail arrives',
        build: buildCubit,
        act: (cubit) async {
          failDetail(const ServerError());
          await cubit.open();
          answerDetail();
          await cubit.retry();
          repository.details.add(_detail());
        },
        expect: () => [
          const PokemonDetailFailure(id: _id, failure: ServerError()),
          _loading,
          PokemonDetailLoaded(id: _id, detail: _detail()),
        ],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O3 asks again from the state that needs a connection',
        build: () => buildCubit(entry: _row),
        act: (cubit) async {
          failDetail(const NoConnection());
          await cubit.open();
          await cubit.retry();
        },
        expect: () => [
          PokemonDetailOffline(id: _id, entry: _row),
          PokemonDetailLoading(id: _id, entry: _row),
          PokemonDetailOffline(id: _id, entry: _row),
        ],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D3 asks again for an id that was not found',
        build: buildCubit,
        act: (cubit) async {
          failDetail(const NotFound());
          await cubit.open();
          await cubit.retry();
        },
        expect: () => const [
          PokemonDetailNotFound(id: _id),
          _loading,
          PokemonDetailNotFound(id: _id),
        ],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        '0005 asks only once while the detail is on its way',
        setUp: holdDetail,
        build: buildCubit,
        act: (cubit) async {
          unawaited(cubit.open());
          await cubit.retry();
        },
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O6 revalidates the detail that shows without leaving it',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details.add(_detail());
          await cubit.retry();
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-N4 asks again although the system reports no network (G-D6)',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          failDetail(const NoConnection());
          await cubit.open();
          await cubit.retry();
        },
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );
    });

    group('connection coming back', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 asks again for the detail that failed for lack of connection',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          failDetail(const NoConnection());
          await cubit.open();
          answerDetail();
          monitor.statuses.add(ConnectionStatus.online);
          await pumpEventQueue();
          repository.details.add(_detail());
        },
        expect: () => [
          const PokemonDetailOffline(id: _id),
          _loading,
          PokemonDetailLoaded(id: _id, detail: _detail()),
        ],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 ensures again the detail that shows, without leaving it',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details.add(_detail());
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 a first report of a network is not the connection coming '
        'back',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details.add(_detail());
          monitor.statuses.add(ConnectionStatus.online);
        },
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 asks for nothing when the connection is lost',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details.add(_detail());
          monitor.statuses
            ..add(ConnectionStatus.online)
            ..add(ConnectionStatus.offline);
        },
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 asks for the detail again when the connection came back '
        'while it was on its way, and it then failed',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final request = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          expect(repository.ensuredIds, equals([_id]));
          answerDetail();
          request.completeError(const NoConnection());
          await opened;
          repository.details.add(_detail());
        },
        expect: () => [PokemonDetailLoaded(id: _id, detail: _detail())],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 asks for nothing more when the detail arrives, although the '
        'connection came back while it was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final request = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          answerDetail();
          request.complete();
          await opened;
        },
        expect: () => const <PokemonDetailState>[],
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D2 shows a failure that is not about the connection without '
        'asking again, although the connection came back meanwhile',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final request = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          answerDetail();
          request.completeError(const ServerError());
          await opened;
        },
        expect: () => const [
          PokemonDetailFailure(id: _id, failure: ServerError()),
        ],
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D2 asks for nothing and changes nothing after a failure that is '
        'not about the connection',
        build: buildCubit,
        act: (cubit) async {
          failDetail(const ServerError());
          await cubit.open();
          answerDetail();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        expect: () => const [
          PokemonDetailFailure(id: _id, failure: ServerError()),
        ],
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O3 says that the detail needs a connection when asking again '
        'fails too',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final request = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          failDetailOnce(const NoConnection());
          request.completeError(const NoConnection());
          await opened;
        },
        expect: () => const [PokemonDetailOffline(id: _id)],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-O10 asks again once for every time the connection came back '
        'while the detail was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final first = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          final second = holdDetail();
          first.completeError(const NoConnection());
          await pumpEventQueue();
          expect(repository.ensuredIds, equals([_id, _id]));
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          answerDetail();
          second.completeError(const NoConnection());
          await opened;
        },
        expect: () => const <PokemonDetailState>[],
        verify: (_) => expect(repository.ensuredIds, equals([_id, _id, _id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D3 asks for nothing and changes nothing in the not-found state',
        build: buildCubit,
        act: (cubit) async {
          failDetail(const NotFound());
          await cubit.open();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        expect: () => const [PokemonDetailNotFound(id: _id)],
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-D3 does not ask again when the connection came back while the '
        'request that found no Pokémon was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final request = holdDetail();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          request.completeError(const NotFound());
          await opened;
        },
        expect: () => const [PokemonDetailNotFound(id: _id)],
        verify: (_) => expect(repository.ensuredIds, equals([_id])),
      );
    });

    group('cancellation', () {
      test('AC-N1 hands the same signal to every request, not cancelled '
          'while the detail is open', () async {
        failDetail(const NoConnection());
        final cubit = buildCubit();
        addTearDown(cubit.close);

        monitor.current = ConnectionStatus.offline;
        await cubit.open();
        await cubit.retry();
        monitor.statuses.add(ConnectionStatus.online);
        await pumpEventQueue();

        final signals = repository.cancellations;
        expect(signals, hasLength(3));
        expect(signals.toSet().single?.isCancelled, isFalse);
      });

      test('AC-N1 cancels the signal of the request on its way when it '
          'closes', () async {
        holdDetail();
        final cubit = buildCubit();
        unawaited(cubit.open());

        await cubit.close();

        expect(repository.cancellations.single?.isCancelled, isTrue);
      });
    });

    group('errors', () {
      final error = StateError('boom');

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-N5 reports an error that is not a failure, and shows an '
        'unexpected response',
        setUp: () => failDetail(error),
        build: buildCubit,
        act: (cubit) => cubit.open(),
        expect: () => const [
          PokemonDetailFailure(id: _id, failure: UnexpectedResponse()),
        ],
        errors: () => [error],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-N5 reports an error of the stream of the detail',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.details.addError(error);
        },
        errors: () => [error],
      );

      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'AC-N5 reports an error of the reports of the system',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          monitor.statuses.addError(error);
        },
        errors: () => [error],
      );
    });

    group('close', () {
      test(
        '0005 asks for nothing and emits nothing once it is closed',
        () async {
          failDetail(const NoConnection());
          final cubit = buildCubit();
          await cubit.open();
          await cubit.close();

          await cubit.retry();

          expect(repository.ensuredIds, equals([_id]));
          expect(cubit.state, equals(const PokemonDetailOffline(id: _id)));
        },
      );

      test(
        '0005 does not ask again for a request that fails as it closes, '
        'although the connection came back while it was on its way',
        () async {
          monitor.current = ConnectionStatus.offline;
          // The request ends, for lack of connection, the moment the Cubit
          // cancels it.
          repository.onEnsurePokemon = () async {
            await repository.cancellations.last?.whenCancelled;
            throw const NoConnection();
          };
          final cubit = buildCubit();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);

          await cubit.close();

          await expectLater(opened, completes);
          expect(repository.ensuredIds, equals([_id]));
        },
      );

      test('0005 stops listening to the detail and to the system', () async {
        final cubit = buildCubit();
        await cubit.open();

        await cubit.close();

        expect(repository.details.hasListener, isFalse);
        expect(monitor.statuses.hasListener, isFalse);
      });

      test(
        '0005 emits nothing when the request fails after it closed',
        () async {
          final request = holdDetail();
          final cubit = buildCubit();
          final opened = cubit.open();

          await cubit.close();
          request.completeError(const NoConnection());

          await expectLater(opened, completes);
          expect(cubit.state, equals(_loading));
        },
      );
    });
  });
}
