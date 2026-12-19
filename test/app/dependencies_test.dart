import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Answers what the system reports, as the plugin would.
class _FakeConnectivity implements Connectivity {
  new(this.current);

  final List<ConnectivityResult> current;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

/// Keeps the source of every error that it receives.
class _RecordingErrorReporter implements ErrorReporter {
  final sources = <String>[];

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    sources.add(source);
  }
}

/// The first page of PokéAPI, with one Pokémon.
final String _firstPage = jsonEncode({
  'count': 1351,
  'next': 'https://pokeapi.co/api/v2/pokemon?offset=20&limit=20',
  'previous': null,
  'results': [
    {'name': 'bulbasaur', 'url': 'https://pokeapi.co/api/v2/pokemon/1/'},
  ],
});

/// How long a query may take in these tests: a database that waits forever
/// fails the test at once instead of at its time limit.
const _query = Duration(seconds: 2);

void main() {
  group(Dependencies, () {
    late List<Uri> requests;
    late PokedexDatabase database;

    setUp(() {
      requests = [];
      database = PokedexDatabase(NativeDatabase.memory());
    });

    tearDown(() => database.close());

    /// The dependencies over a server that answers with [respond].
    Dependencies composeOver(
      Future<http.Response> Function(http.Request request) respond, {
      List<ConnectivityResult> connectivity = const [ConnectivityResult.wifi],
      DateTime Function() now = DateTime.now,
    }) => Dependencies.compose(
      httpClient: MockClient((request) {
        requests.add(request.url);
        return respond(request);
      }),
      database: database,
      connectivity: _FakeConnectivity(connectivity),
      now: now,
    );

    group('compose', () {
      test('AC-L1 asks PokéAPI through the given client and saves the page '
          'in the given database', () async {
        final dependencies = composeOver(
          (_) async => http.Response(_firstPage, 200),
        );

        await dependencies.repository.ensurePage(0);
        final listing = await database.watchListing().first;

        expect(
          requests,
          equals([
            Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=20&offset=0'),
          ]),
        );
        expect(
          listing.entries.map((entry) => entry.name),
          equals(['bulbasaur']),
        );
      });

      test(
        'AC-O10 dates every request with the clock that it hands on',
        () async {
          final dependencies = composeOver(
            (request) async =>
                throw http.ClientException('offline', request.url),
            now: () => DateTime(2000),
          );
          final attempts = <NetworkAttempt>[];
          dependencies.repository.networkAttempts.listen(attempts.add);

          await expectLater(
            dependencies.repository.ensurePage(0),
            throwsA(isA<NoConnection>()),
          );
          await pumpEventQueue();

          expect(
            attempts,
            equals([
              NetworkAttempt(
                outcome: NetworkOutcome.noConnection,
                startedAt: DateTime(2000),
              ),
            ]),
          );
          expect(dependencies.now(), equals(DateTime(2000)));
        },
      );

      test('AC-O1 watches the connection that the system reports', () {
        final dependencies = composeOver(
          (_) async => http.Response('', 500),
          connectivity: [ConnectivityResult.none],
        );

        expect(
          dependencies.connectionMonitor.watchStatus(),
          emits(ConnectionStatus.offline),
        );
      });
    });

    group('open', () {
      setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

      test(
        'AC-N5 reports to the reporter it is given that the database of '
        'the device did not open, and says the storage is temporary',
        () async {
          // Without a device nothing answers where the file of the database
          // goes, so it does not open.
          final reporter = _RecordingErrorReporter();
          // drift lets the same failure reach the zone as well: the app runs
          // in one that reports it too.
          final escaped = <Object>[];

          final dependencies = await runZonedGuarded(
            () => Dependencies.open(reporter),
            (error, _) => escaped.add(error),
          )!;

          expect(reporter.sources, equals(['database']));
          expect(dependencies.storage, equals(StorageStatus.temporary));
        },
      );

      test('AC-N5 starts on a database in memory that answers, not on the '
          'one of the device that did not open', () async {
        final escaped = <Object>[];

        final listing = await runZonedGuarded(() async {
          final dependencies = await Dependencies.open(
            _RecordingErrorReporter(),
          );
          return await dependencies.repository.watchPokedex().first.timeout(
            _query,
          );
        }, (error, _) => escaped.add(error))!;

        expect(listing.entries, isEmpty);
      });
    });
  });

  group('decodeJsonInBackground', () {
    test('AC-D1 decodes a response without blocking the thread of the '
        'interface', () async {
      final body = jsonEncode([
        for (var id = 0; id < 200000; id++) {'id': id, 'name': 'pokemon-$id'},
      ]);
      var ticks = 0;
      final clock = Timer.periodic(
        const Duration(milliseconds: 1),
        (_) => ticks++,
      );
      addTearDown(clock.cancel);

      final decoded = await decodeJsonInBackground(body);

      expect(
        decoded,
        isA<List<Object?>>().having((it) => it.length, 'length', 200000),
      );
      // Decoded on this thread, nothing else would run until it ended.
      expect(ticks, greaterThan(2));
    });
  });

  group('openDatabase', () {
    late List<String> opened;
    late _RecordingErrorReporter reporter;

    setUp(() {
      opened = [];
      reporter = _RecordingErrorReporter();
    });

    /// A database in memory that writes down [name] when it opens.
    QueryExecutor database(String name) =>
        NativeDatabase.memory(setup: (_) => opened.add(name));

    Future<({PokedexDatabase database, StorageStatus storage})> open(
      QueryExecutor Function(void Function() temporary) persistent, {
      Duration timeLimit = const Duration(milliseconds: 50),
    }) async {
      final result = await openDatabase(
        persistent: persistent,
        inMemory: () => database('memory'),
        reporter: reporter,
        timeLimit: timeLimit,
      );
      addTearDown(result.database.close);
      await result.database.watchListing().first.timeout(_query);
      return result;
    }

    test('0003 keeps the database of the device when it opens in time, as '
        'persistent storage', () async {
      final result = await open((_) => database('device'));

      expect(opened, equals(['device']));
      expect(result.storage, equals(StorageStatus.persistent));
      expect(reporter.sources, isEmpty);
    });

    test('AC-N5 reports a database that does not open in time and starts '
        'on one in memory, as temporary storage', () async {
      final result = await open(
        (_) => LazyDatabase(() => Completer<QueryExecutor>().future),
      );

      expect(opened, equals(['memory']));
      expect(result.storage, equals(StorageStatus.temporary));
      expect(reporter.sources, equals(['database']));
    });

    test('AC-N5 reports a database that fails to open and starts on one in '
        'memory, as temporary storage', () async {
      final result = await open(
        (_) => LazyDatabase(() async => throw StateError('no worker')),
      );

      expect(opened, equals(['memory']));
      expect(result.storage, equals(StorageStatus.temporary));
      expect(reporter.sources, equals(['database']));
    });

    test('AC-N5 reports the storage in memory that the browser leaves, as '
        'temporary storage', () async {
      final result = await open((temporary) {
        temporary();
        return database('device in memory');
      });

      expect(opened, equals(['device in memory']));
      expect(result.storage, equals(StorageStatus.temporary));
      expect(reporter.sources, equals(['database']));
    });

    testWidgets('0003 gives the database of the device 30 seconds to open, '
        'as a first visit downloads its worker and its SQLite', (tester) async {
      ({PokedexDatabase database, StorageStatus storage})? result;
      unawaited(
        openDatabase(
          persistent: (_) =>
              LazyDatabase(() => Completer<QueryExecutor>().future),
          inMemory: () => database('memory'),
          reporter: reporter,
        ).then((opened) => result = opened),
      );

      await tester.pump(const Duration(seconds: 29));
      final before = result;
      await tester.pump(const Duration(seconds: 2));
      addTearDown(() => result?.database.close());

      expect(before, isNull);
      expect(result?.storage, equals(StorageStatus.temporary));
    });
  });

  group('onStorageChosen', () {
    WasmDatabaseResult on(WasmStorageImplementation storage) =>
        WasmDatabaseResult(
          DatabaseConnection(NativeDatabase.memory()),
          storage,
          const {},
        );

    // Every implementation that keeps the data.
    final persistent = WasmStorageImplementation.values.where(
      (storage) => storage.storageApi != null,
    );

    test('AC-N5 calls memory storage temporary', () {
      var temporary = 0;

      onStorageChosen(() => temporary++)(
        on(WasmStorageImplementation.inMemory),
      );

      expect(temporary, equals(1));
    });

    test('0003 calls the private file system and IndexedDB persistent', () {
      var temporary = 0;

      for (final storage in persistent) {
        onStorageChosen(() => temporary++)(on(storage));
      }

      expect(persistent, hasLength(4));
      expect(temporary, equals(0));
    });
  });
}
