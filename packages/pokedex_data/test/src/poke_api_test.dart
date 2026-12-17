import 'package:pokedex_data/pokedex_data.dart';
import 'package:test/test.dart';

void main() {
  group('pokeApiBaseUrl', () {
    test('AC-L1 resolves the paginated list endpoint of PokéAPI v2', () {
      final firstPage = pokeApiBaseUrl.resolve('pokemon?limit=20&offset=0');

      expect(
        firstPage.toString(),
        equals('https://pokeapi.co/api/v2/pokemon?limit=20&offset=0'),
      );
    });
  });
}
