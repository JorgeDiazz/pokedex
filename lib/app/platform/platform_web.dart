import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:fetch_client/fetch_client.dart';
import 'package:http/http.dart' as http;
import 'package:sqlite3/wasm.dart';

/// The HTTP client of the browser.
///
/// It never answers from the HTTP cache of the browser and stores nothing
/// in it: the local database is the only cache (decision 0003). PokéAPI
/// lets the browser keep its answers for 24 hours, so with the default
/// client a refresh could bring nothing new, and a request answered from
/// that cache would report the network reached while there is none.
///
/// The client of the `http` package cannot choose the cache of a request,
/// so this one comes from `fetch_client`. PokéAPI is on another origin,
/// which asks for the CORS mode.
http.Client createHttpClient() =>
    FetchClient(mode: RequestMode.cors, cache: RequestCache.noStore);

/// A database in memory, for when the one of the browser does not open.
///
/// It runs SQLite on the thread of the page, without the worker that may be
/// what failed to load.
QueryExecutor openMemoryDatabase() => DatabaseConnection.delayed(
  Future(() async {
    final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'))
      // SQLite on WebAssembly has no file system of its own: without one it
      // cannot open even a database in memory.
      ..registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
    return DatabaseConnection(WasmDatabase.inMemory(sqlite3));
  }),
);
