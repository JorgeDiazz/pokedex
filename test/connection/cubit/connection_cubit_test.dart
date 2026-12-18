import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../architecture/rules.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  final statuses = StreamController<ConnectionStatus>(sync: true);

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

class _FakePokemonRepository implements PokemonRepository {
  final attempts = StreamController<NetworkAttempt>.broadcast(sync: true);

  @override
  Stream<NetworkAttempt> get networkAttempts => attempts.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group(ConnectionCubit, () {
    late _FakeConnectionMonitor monitor;
    late _FakePokemonRepository repository;

    /// What the clock of the Cubit and of the repository reads.
    late DateTime now;

    setUp(() {
      monitor = _FakeConnectionMonitor();
      repository = _FakePokemonRepository();
      now = DateTime(2026, 12, 18, 10);
    });

    ConnectionCubit buildCubit() => ConnectionCubit(
      connectionMonitor: monitor,
      repository: repository,
      now: () => now,
    );

    /// Moves the clock one second forward.
    void wait() => now = now.add(const Duration(seconds: 1));

    /// Reports a request that began at [startedAt], which is now unless it
    /// is given, and ended with [outcome].
    void report(NetworkOutcome outcome, {DateTime? startedAt}) => repository
        .attempts
        .add(NetworkAttempt(outcome: outcome, startedAt: startedAt ?? now));

    group('constructor', () {
      test('AC-O1 starts without the notice, before any signal', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state, equals(ConnectionStatus.online));
      });

      test('0005 listens to the network attempts from its creation, so that '
          'it misses none', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(repository.attempts.hasListener, isTrue);
      });

      test('AC-S2 imports only package:bloc, equatable and the domain', () {
        final sources = sourcesIn(Directory.current, ['lib/connection/cubit']);

        expect(sources, isNotEmpty);
        expect(importsOutside(sources, cubitImports), isEmpty);
      });
    });

    group('system reports', () {
      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O1 shows the notice when the system reports no network',
        build: buildCubit,
        act: (_) => monitor.statuses.add(ConnectionStatus.offline),
        expect: () => const [ConnectionStatus.offline],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O10 hides the notice when the system reports a network again',
        build: buildCubit,
        act: (_) => monitor.statuses
          ..add(ConnectionStatus.offline)
          ..add(ConnectionStatus.online),
        expect: () => const [ConnectionStatus.offline, ConnectionStatus.online],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        '0005 a first report of a network changes nothing',
        build: buildCubit,
        act: (_) => monitor.statuses.add(ConnectionStatus.online),
        expect: () => const <ConnectionStatus>[],
      );
    });

    group('network attempts', () {
      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O1 shows the notice when a request fails for lack of connection',
        build: buildCubit,
        act: (_) => report(NetworkOutcome.noConnection),
        expect: () => const [ConnectionStatus.offline],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O10 hides the notice when a request gets its response',
        build: buildCubit,
        act: (_) {
          report(NetworkOutcome.noConnection);
          report(NetworkOutcome.reached);
        },
        expect: () => const [ConnectionStatus.offline, ConnectionStatus.online],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-N4 a response counts over a system that reports no network',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          report(NetworkOutcome.reached);
        },
        expect: () => const [ConnectionStatus.offline, ConnectionStatus.online],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-N4 a request without connection counts over a system that '
        'reports a network',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.online);
          report(NetworkOutcome.noConnection);
        },
        expect: () => const [ConnectionStatus.offline],
      );
    });

    group('failures of requests that began earlier', () {
      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O10 ignores a failure whose request began before the network '
        'came back',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          final began = now;
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          report(NetworkOutcome.noConnection, startedAt: began);
        },
        expect: () => const [ConnectionStatus.offline, ConnectionStatus.online],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O10 compares with the last time the network came back',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          final began = now;
          wait();
          monitor.statuses.add(ConnectionStatus.offline);
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          report(NetworkOutcome.noConnection, startedAt: began);
        },
        expect: () => const [
          ConnectionStatus.offline,
          ConnectionStatus.online,
          ConnectionStatus.offline,
          ConnectionStatus.online,
        ],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O1 shows the notice for a failure whose request began after the '
        'network came back',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          report(NetworkOutcome.noConnection);
        },
        expect: () => const [
          ConnectionStatus.offline,
          ConnectionStatus.online,
          ConnectionStatus.offline,
        ],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O1 counts a failure whose request began at the moment the '
        'network came back',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          report(NetworkOutcome.noConnection);
        },
        expect: () => const [
          ConnectionStatus.offline,
          ConnectionStatus.online,
          ConnectionStatus.offline,
        ],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-O1 counts a failure that began before the first report of a '
        'network, which is not the network coming back',
        build: buildCubit,
        act: (_) {
          final began = now;
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          report(NetworkOutcome.noConnection, startedAt: began);
        },
        expect: () => const [ConnectionStatus.offline],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-N4 a response counts whenever its request began',
        build: buildCubit,
        act: (_) {
          monitor.statuses.add(ConnectionStatus.offline);
          final began = now;
          wait();
          monitor.statuses.add(ConnectionStatus.online);
          wait();
          report(NetworkOutcome.noConnection);
          report(NetworkOutcome.reached, startedAt: began);
        },
        expect: () => const [
          ConnectionStatus.offline,
          ConnectionStatus.online,
          ConnectionStatus.offline,
          ConnectionStatus.online,
        ],
      );
    });

    group('errors', () {
      final error = StateError('boom');

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-N5 reports an error of the system reports',
        build: buildCubit,
        act: (_) => monitor.statuses.addError(error),
        expect: () => const <ConnectionStatus>[],
        errors: () => [error],
      );

      blocTest<ConnectionCubit, ConnectionStatus>(
        'AC-N5 reports an error of the network attempts',
        build: buildCubit,
        act: (_) => repository.attempts.addError(error),
        expect: () => const <ConnectionStatus>[],
        errors: () => [error],
      );
    });

    group('close', () {
      test('0005 stops listening to both signals', () async {
        final cubit = buildCubit();

        await cubit.close();

        expect(monitor.statuses.hasListener, isFalse);
        expect(repository.attempts.hasListener, isFalse);
      });
    });
  });
}
