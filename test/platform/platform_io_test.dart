import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';
import 'package:pokedex/app/platform/platform_io.dart';
import 'package:pokedex_data/pokedex_data.dart';

void main() {
  group('createHttpClient', () {
    test('AC-L14 sends every request to the network on Android and iOS, '
        'whose HTTP client keeps no cache', () {
      final client = createHttpClient();
      addTearDown(client.close);

      expect(client, isA<IOClient>());
    });
  });

  group('openMemoryDatabase', () {
    test('0003 opens a database in memory, for when the one of the device '
        'does not open', () async {
      final database = PokedexDatabase(openMemoryDatabase());
      addTearDown(database.close);

      final listing = await database.watchListing().first;

      expect(listing.entries, isEmpty);
    });
  });
}
