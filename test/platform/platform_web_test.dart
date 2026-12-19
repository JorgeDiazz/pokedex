@TestOn('browser')
library;

import 'package:fetch_client/fetch_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/platform/platform_web.dart';
import 'package:pokedex_data/pokedex_data.dart';

void main() {
  group('createHttpClient', () {
    test('AC-L14 sends every request to the network in the browser, never '
        'to its HTTP cache', () {
      final client = createHttpClient();
      addTearDown(client.close);

      expect(
        client,
        isA<FetchClient>()
            .having((client) => client.cache, 'cache', RequestCache.noStore)
            .having((client) => client.mode, 'mode', RequestMode.cors),
      );
    });
  });

  group('openMemoryDatabase', () {
    // The page of these tests serves this folder, where sqlite3.wasm links
    // to the one of web/: the database loads it as the app does.
    test('0003 opens a database in memory without the worker, for when the '
        'one of the browser does not open', () async {
      final database = PokedexDatabase(openMemoryDatabase());
      addTearDown(database.close);

      final listing = await database.watchListing().first;

      expect(listing.entries, isEmpty);
    });
  });
}
