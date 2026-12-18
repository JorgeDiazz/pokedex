import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

void main() {
  group(PokedexEntry, () {
    final sprite = Uri.parse('https://sprites.test/pokemon/25.png');

    PokedexEntry createSubject({
      int id = 25,
      String name = 'pikachu',
      Uri? spriteUrl,
      PokemonType? primaryType,
    }) => PokedexEntry(
      id: id,
      name: name,
      spriteUrl: spriteUrl ?? sprite,
      primaryType: primaryType,
    );

    test('AC-L2 two entries with the same values are equal', () {
      expect(
        createSubject(primaryType: PokemonType.electric),
        equals(createSubject(primaryType: PokemonType.electric)),
      );
    });

    test('AC-L2 another id, name or sprite makes a different entry', () {
      final others = [
        createSubject(id: 10001),
        createSubject(name: 'deoxys-attack'),
        createSubject(spriteUrl: Uri.parse('https://sprites.test/other.png')),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });

    test('AC-L15 the type of an opened row makes a different entry', () {
      expect(
        createSubject(primaryType: PokemonType.electric),
        isNot(equals(createSubject())),
      );
    });
  });
}
