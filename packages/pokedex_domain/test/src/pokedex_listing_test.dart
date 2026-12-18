import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

void main() {
  group(PokedexListing, () {
    /// The first [count] entries of a Pokédex, with the ids from 1 on.
    List<PokedexEntry> entries(int count) => [
      for (var id = 1; id <= count; id++)
        PokedexEntry(
          id: id,
          name: 'pokemon-$id',
          spriteUrl: Uri.parse('https://sprites.test/pokemon/$id.png'),
          primaryType: null,
        ),
    ];

    PokedexListing createSubject({
      List<PokedexEntry>? saved,
      bool hasNextPage = true,
      int? totalCount = 1351,
      int openedCount = 0,
    }) => PokedexListing(
      entries: saved ?? entries(2),
      hasNextPage: hasNextPage,
      totalCount: totalCount,
      openedCount: openedCount,
    );

    test('AC-O6 two listings of the same saved data are equal', () {
      expect(createSubject(), equals(createSubject()));
    });

    test('AC-O6 other entries or another order make a different listing', () {
      final others = [
        createSubject(saved: entries(1)),
        createSubject(saved: entries(2).reversed.toList()),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });

    test('AC-L11 losing the next page makes a different listing', () {
      expect(createSubject(hasNextPage: false), isNot(equals(createSubject())));
    });

    test('AC-L15 another total or opened count makes a different listing', () {
      final others = [
        createSubject(totalCount: 1352),
        createSubject(totalCount: null),
        createSubject(openedCount: 1),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });

    group('isKnownEmpty', () {
      test('AC-L7 is true when the first page is saved without entries', () {
        final listing = createSubject(
          saved: [],
          hasNextPage: false,
          totalCount: 0,
        );

        expect(listing.isKnownEmpty, isTrue);
      });

      test('AC-L7 is false while no page is saved', () {
        final listing = createSubject(saved: [], totalCount: null);

        expect(listing.isKnownEmpty, isFalse);
      });

      test('AC-L7 is false when there are entries', () {
        expect(createSubject().isKnownEmpty, isFalse);
      });
    });

    group('firstPages', () {
      test('AC-L1 one page asked for shows the first 20 saved entries', () {
        final listing = createSubject(saved: entries(60));

        expect(listing.firstPages(1), equals(entries(20)));
      });

      test('AC-L8 every page asked for shows 20 entries more', () {
        final listing = createSubject(saved: entries(60));

        expect(listing.firstPages(2), equals(entries(40)));
      });

      test('AC-L11 shows the entries there are when the pages have fewer', () {
        final listing = createSubject(saved: entries(45), hasNextPage: false);

        expect(listing.firstPages(3), equals(entries(45)));
      });
    });

    group('endsWithin', () {
      test('AC-L11 is true when no page follows and nothing is left over', () {
        final listing = createSubject(saved: entries(45), hasNextPage: false);

        expect(listing.endsWithin(3), isTrue);
      });

      test('AC-L11 is true when the last page is full', () {
        final listing = createSubject(saved: entries(40), hasNextPage: false);

        expect(listing.endsWithin(2), isTrue);
      });

      test('AC-L11 is false while a page follows the last saved one', () {
        final listing = createSubject(saved: entries(40));

        expect(listing.endsWithin(2), isFalse);
      });

      test('AC-L11 is false while saved entries are beyond the pages', () {
        final listing = createSubject(saved: entries(45), hasNextPage: false);

        expect(listing.endsWithin(2), isFalse);
      });
    });
  });
}
