@TestOn('browser')
library;

import 'package:fetch_client/fetch_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/platform/platform_web.dart';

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
}
