import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pokedex/app/connectivity_monitor.dart';
import 'package:pokedex/app/platform/platform_io.dart'
    if (dart.library.js_interop) 'package:pokedex/app/platform/platform_web.dart'
    as platform;
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// How long the database of the device has to open.
///
/// A worker that does not load leaves the first query waiting forever,
/// without an error, and a first visit to the web app downloads about
/// 1.1 MB of worker and SQLite before it opens (decision 0003).
const _databaseTimeLimit = Duration(seconds: 30);

/// The dependencies that the app is built on, made once when it starts.
///
/// This is the only place that knows the data package and the platform
/// plugins (decision 0001): the rest of the app sees the contracts of the
/// domain.
class Dependencies {
  /// Creates the dependencies from parts that are already built.
  const new({
    required this.repository,
    required this.connectionMonitor,
    required this.now,
    this.storage = StorageStatus.persistent,
  });

  /// Builds every dependency over the edges of a platform: the HTTP
  /// [httpClient], the local [database] and the [connectivity] plugin.
  ///
  /// [now] is the one clock of the app. The repository dates every request
  /// with it, and the connection Cubit compares those dates with it
  /// (decision 0005). [decodeJson] turns the text of a response into JSON.
  factory compose({
    required http.Client httpClient,
    required PokedexDatabase database,
    required Connectivity connectivity,
    StorageStatus storage = StorageStatus.persistent,
    DateTime Function() now = DateTime.now,
    Future<Object?> Function(String body) decodeJson = decodeJsonInBackground,
  }) => Dependencies(
    repository: CachedPokemonRepository(
      api: PokeApiClient(httpClient: httpClient, decodeJson: decodeJson),
      database: database,
      now: now,
    ),
    connectionMonitor: ConnectivityMonitor(connectivity),
    now: now,
    storage: storage,
  );

  /// The real dependencies of the platform that the app runs on.
  ///
  /// A database of the device that does not open goes to [reporter], and
  /// the app starts on one in memory, as [StorageStatus.temporary].
  static Future<Dependencies> open(ErrorReporter reporter) async {
    final (:database, :storage) = await openDatabase(
      persistent: _deviceDatabase,
      inMemory: platform.openMemoryDatabase,
      reporter: reporter,
    );
    return Dependencies.compose(
      httpClient: platform.createHttpClient(),
      database: database,
      connectivity: Connectivity(),
      storage: storage,
    );
  }

  /// What the screens show, through the local database (decision 0003).
  final PokemonRepository repository;

  /// What the system reports about the connection.
  final ConnectionMonitor connectionMonitor;

  /// The clock that the [repository] dates its requests with.
  final DateTime Function() now;

  /// Whether what the [repository] saves outlives the app.
  final StorageStatus storage;
}

/// Decodes [body] away from the thread of the interface.
///
/// A detail weighs up to 500 KB (decision 0007). On the web there are no
/// isolates, and it is decoded on the same thread.
Future<Object?> decodeJsonInBackground(String body) =>
    compute(jsonDecode, body);

/// Opens the database that [persistent] gives, or the one that [inMemory]
/// gives when that one fails or does not open within [timeLimit].
///
/// Opening includes creating or migrating the tables, so a database that
/// opens here is one that the app can use. [persistent] receives a function
/// to call when the storage it got keeps nothing either: a browser can give
/// drift only memory.
///
/// Either way the app starts, and the storage is [StorageStatus.temporary]:
/// [reporter] hears why, and the screens tell the user (AC-O7, AC-N5).
Future<({PokedexDatabase database, StorageStatus storage})> openDatabase({
  required QueryExecutor Function(void Function() temporary) persistent,
  required QueryExecutor Function() inMemory,
  required ErrorReporter reporter,
  Duration timeLimit = _databaseTimeLimit,
}) async {
  var temporary = false;
  final database = PokedexDatabase(persistent(() => temporary = true));
  try {
    await database.customSelect('SELECT 1').get().timeout(timeLimit);
  } on Object catch (error, stackTrace) {
    // ponytail: the database that failed is left as it is. Closing one that
    // waits forever would wait forever too.
    reporter.report(error, stackTrace, source: 'database');
    return (
      database: PokedexDatabase(inMemory()),
      storage: StorageStatus.temporary,
    );
  }
  if (!temporary) {
    return (database: database, storage: StorageStatus.persistent);
  }
  reporter.report(
    StateError('The storage of the browser keeps nothing: data in memory'),
    StackTrace.current,
    source: 'database',
  );
  return (database: database, storage: StorageStatus.temporary);
}

/// What drift tells on the web once it chose where the database lives:
/// [temporary] runs when it lives in memory.
void Function(WasmDatabaseResult result) onStorageChosen(
  void Function() temporary,
) => (result) {
  if (result.chosenImplementation.storageApi == null) temporary();
};

/// The database of the device: a file on Android and iOS, and on the web the
/// storage that the browser offers, picked by drift.
QueryExecutor _deviceDatabase(void Function() temporary) => driftDatabase(
  name: 'pokedex',
  web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.js'),
    onResult: onStorageChosen(temporary),
  ),
);
