import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart'
    show ApplyInterceptor, BatchedStatements, QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

/// A moment in local time, which is how the database gives its dates back.
final _noon = DateTime(2026, 12, 18, 12);

/// The entries of the page that starts with the Pokémon [firstId].
List<PokedexEntry> _entries(int firstId, {int count = pokedexPageSize}) => [
  for (var id = firstId; id < firstId + count; id++) _entry(id),
];

PokedexEntry _entry(int id, {List<PokemonType> types = const []}) =>
    PokedexEntry(
      id: id,
      name: 'pokemon-$id',
      spriteUrl: spriteUrlOf(id),
      types: types,
    );

PokemonDetail _detail(
  int id, {
  List<PokemonType> types = const [PokemonType.electric],
  Uri? artworkUrl,
}) => PokemonDetail(
  id: id,
  name: 'pokemon-$id',
  spriteUrl: spriteUrlOf(id),
  artworkUrl: artworkUrl,
  types: types,
  heightMeters: 0.4,
  weightKilograms: 6,
  abilities: const [
    PokemonAbility(name: 'static', isHidden: false),
    PokemonAbility(name: 'lightning-rod', isHidden: true),
  ],
  stats: const PokemonStats(
    hp: 35,
    attack: 55,
    defense: 40,
    specialAttack: 50,
    specialDefense: 50,
    speed: 90,
  ),
);

Uri _image(int number) => Uri.parse('https://example.com/images/$number.png');

Uint8List _bytes(int length, {int fill = 7}) =>
    Uint8List(length)..fillRange(0, length, fill);

/// Lets a test see every statement on its way to SQLite, and break one.
class _Statements extends QueryInterceptor {
  /// Runs before each statement, with its SQL. What it throws, the
  /// statement fails with.
  void Function(String sql)? before;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    before?.call(statement);
    return executor.runSelect(statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    before?.call(statement);
    return executor.runInsert(statement, args);
  }

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    before?.call(statement);
    return executor.runDelete(statement, args);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) {
    statements.statements.forEach(before ?? (_) {});
    return executor.runBatched(statements);
  }
}

void main() {
  group(PokedexDatabase, () {
    late _Statements statements;
    late PokedexDatabase database;

    setUp(() {
      statements = _Statements();
      database = PokedexDatabase(
        NativeDatabase.memory().interceptWith(statements),
      );
      addTearDown(database.close);
    });

    /// Collects what [stream] emits until the test ends.
    List<T> emissionsOf<T>(Stream<T> stream) {
      final emissions = <T>[];
      final subscription = stream.listen(emissions.add);
      addTearDown(subscription.cancel);
      return emissions;
    }

    Future<void> savePage(
      int page,
      List<PokedexEntry> entries, {
      bool hasNextPage = true,
      int totalCount = 1351,
      DateTime? savedAt,
      bool markOtherPagesStale = false,
    }) => database.savePage(
      page: page,
      entries: entries,
      hasNextPage: hasNextPage,
      totalCount: totalCount,
      savedAt: savedAt ?? _noon,
      markOtherPagesStale: markOtherPagesStale,
    );

    Future<List<int>> listedIds() async => (await database.watchListing().first)
        .entries
        .map((entry) => entry.id)
        .toList();

    group('watchListing', () {
      test('emits a listing with no entries, with a next page and with no '
          'total while no page is saved', () async {
        expect(
          await database.watchListing().first,
          equals(
            const PokedexListing(
              entries: [],
              hasNextPage: true,
              totalCount: null,
              openedCount: 0,
            ),
          ),
        );
      });

      test('G-D7 emits a page once it is written, in the order of '
          'PokéAPI', () async {
        final listings = emissionsOf(database.watchListing());
        await pumpEventQueue();

        await savePage(0, _entries(1));
        await pumpEventQueue();

        expect(listings.first.entries, isEmpty);
        expect(
          listings.last,
          equals(
            PokedexListing(
              entries: _entries(1),
              hasNextPage: true,
              totalCount: 1351,
              openedCount: 0,
            ),
          ),
        );
      });

      test('emits a page that is replaced as one change, never half '
          'replaced', () async {
        await savePage(0, _entries(1));
        final listings = emissionsOf(database.watchListing());
        await pumpEventQueue();

        await savePage(0, _entries(101));
        await pumpEventQueue();

        expect(
          listings.map((listing) => listing.entries.first.id),
          equals([1, 101]),
        );
        expect(listings.last.entries, equals(_entries(101)));
      });

      test('reads each listing in one go: a page that is written while a '
          'listing is read is not mixed into it', () async {
        await savePage(0, _entries(1));
        final outside = Zone.current;
        Future<void>? written;
        statements.before = (sql) {
          if (written == null && sql.contains('FROM "pokedex_entries"')) {
            written = outside.run(
              () => savePage(
                0,
                _entries(101, count: 5),
                hasNextPage: false,
                totalCount: 5,
              ),
            );
          }
        };

        final listings = emissionsOf(database.watchListing());
        await pumpEventQueue();

        expect(written, isNotNull);
        expect(
          listings.map(
            (listing) => (
              first: listing.entries.first.id,
              entries: listing.entries.length,
              hasNextPage: listing.hasNextPage,
              total: listing.totalCount,
            ),
          ),
          equals([
            (first: 1, entries: 20, hasNextPage: true, total: 1351),
            (first: 101, entries: 5, hasNextPage: false, total: 5),
          ]),
        );
      });

      test('AC-L15 marks an entry with the types of its detail as soon as '
          'the detail is saved', () async {
        await savePage(0, _entries(1));
        final listings = emissionsOf(database.watchListing());
        await pumpEventQueue();

        await database.saveDetail(
          _detail(4, types: const [PokemonType.fire, PokemonType.flying]),
          savedAt: _noon,
        );
        await pumpEventQueue();

        expect(listings.first.entries[3], equals(_entry(4)));
        expect(
          listings.last.entries[3],
          equals(
            _entry(4, types: const [PokemonType.fire, PokemonType.flying]),
          ),
        );
        expect(
          listings.last.entries.where((entry) => entry.types.isNotEmpty),
          hasLength(1),
        );
      });

      test('AC-L15 counts every saved detail, also that of a Pokémon whose '
          'entry is not saved', () async {
        await savePage(0, _entries(1));
        await database.saveDetail(_detail(4), savedAt: _noon);
        await database.saveDetail(_detail(10001), savedAt: _noon);

        final listing = await database.watchListing().first;

        expect(listing.openedCount, equals(2));
      });

      test('AC-L11 says that no page follows only when the last saved page '
          'says so', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21, count: 11), hasNextPage: false);

        final listing = await database.watchListing().first;

        expect(listing.hasNextPage, isFalse);
        expect(listing.entries, hasLength(31));
      });

      test('says that a page follows while the last saved page has one, '
          'whatever an earlier page said', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));

        final listing = await database.watchListing().first;

        expect(listing.hasNextPage, isTrue);
      });

      test('gives the total that came with the page that was written last, '
          'also when every page is written at the same instant', () async {
        await savePage(0, _entries(1), totalCount: 1350);
        await savePage(1, _entries(21), totalCount: 1360);
        await savePage(0, _entries(1), totalCount: 1352);

        final listing = await database.watchListing().first;

        expect(listing.totalCount, equals(1352));
      });

      test('keeps the total when a refresh marks the other pages', () async {
        await savePage(0, _entries(1), totalCount: 1350);
        await savePage(1, _entries(21), totalCount: 1350);

        await savePage(
          0,
          _entries(1),
          totalCount: 1352,
          markOtherPagesStale: true,
        );

        expect((await database.watchListing().first).totalCount, equals(1352));
      });

      test('AC-L7 knows that the Pokédex is empty when the first page is '
          'saved without entries', () async {
        await savePage(0, const [], hasNextPage: false, totalCount: 0);

        final listing = await database.watchListing().first;

        expect(listing.isKnownEmpty, isTrue);
        expect(listing.hasNextPage, isFalse);
      });
    });

    group('savePage', () {
      test('AC-O6 replaces only the entries of that page', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));
        await savePage(2, _entries(41));

        await savePage(1, _entries(121));

        expect(
          await listedIds(),
          equals([
            ..._entries(1).map((entry) => entry.id),
            ..._entries(121).map((entry) => entry.id),
            ..._entries(41).map((entry) => entry.id),
          ]),
        );
      });

      test('replaces a page with one that has fewer entries', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));

        await savePage(1, _entries(21, count: 3), hasNextPage: false);

        expect(await listedIds(), hasLength(23));
      });

      test('deletes the entries and the pages saved after a page that '
          'turns out to be the last one', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));
        await savePage(2, _entries(41));

        await savePage(0, _entries(1, count: 5), hasNextPage: false);

        expect(await listedIds(), equals([1, 2, 3, 4, 5]));
        expect(await database.pageSavedAt(1), isNull);
        expect(await database.pageSavedAt(2), isNull);
        expect((await database.watchListing().first).hasNextPage, isFalse);
      });

      test('saves a page past the end of the list as a page with no '
          'entries and no page after it', () async {
        await savePage(0, _entries(1));

        await savePage(1, const [], hasNextPage: false);

        final listing = await database.watchListing().first;
        expect(listing.entries, equals(_entries(1)));
        expect(listing.hasNextPage, isFalse);
        expect(await database.pageSavedAt(1), equals(_noon));
      });

      test('emits a page past the end of the list, which changes no '
          'entry', () async {
        await savePage(0, _entries(1));
        final listings = emissionsOf(database.watchListing());
        await pumpEventQueue();

        await savePage(1, const [], hasNextPage: false);
        await pumpEventQueue();

        expect(listings.first.hasNextPage, isTrue);
        expect(listings.last.hasNextPage, isFalse);
      });

      test('AC-L14 marks every other page as saved long ago when it is '
          'asked to', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));
        await savePage(2, _entries(41));
        final later = _noon.add(const Duration(hours: 1));

        await savePage(
          0,
          _entries(1),
          savedAt: later,
          markOtherPagesStale: true,
        );

        final longAgo = DateTime.fromMillisecondsSinceEpoch(0);
        expect(await database.pageSavedAt(0), equals(later));
        expect(await database.pageSavedAt(1), equals(longAgo));
        expect(await database.pageSavedAt(2), equals(longAgo));
        expect(await listedIds(), hasLength(60));
      });

      test('leaves the date of the other pages alone when it is not asked '
          'to mark them', () async {
        await savePage(0, _entries(1));
        await savePage(1, _entries(21));

        await savePage(
          0,
          _entries(1),
          savedAt: _noon.add(const Duration(hours: 1)),
        );

        expect(await database.pageSavedAt(1), equals(_noon));
      });
    });

    group('pageSavedAt', () {
      test('is null for a page that is not saved', () async {
        await savePage(0, _entries(1));

        expect(await database.pageSavedAt(1), isNull);
      });

      test('is when the page was saved, to the millisecond', () async {
        await savePage(0, _entries(1));
        await savePage(
          1,
          _entries(21),
          savedAt: _noon.add(const Duration(milliseconds: 5999)),
        );

        expect(await database.pageSavedAt(0), equals(_noon));
        expect(
          await database.pageSavedAt(1),
          equals(_noon.add(const Duration(milliseconds: 5999))),
        );
      });
    });

    group('watchDetail', () {
      test('emits null while the detail is not saved', () async {
        await database.saveDetail(_detail(4), savedAt: _noon);

        expect(await database.watchDetail(25).first, isNull);
      });

      test('G-D7 emits the detail once it is written, and again when it is '
          'replaced', () async {
        final details = emissionsOf(database.watchDetail(25));
        await pumpEventQueue();

        await database.saveDetail(_detail(25), savedAt: _noon);
        await pumpEventQueue();
        final replacement = _detail(
          25,
          types: const [PokemonType.electric, PokemonType.steel],
        );
        await database.saveDetail(replacement, savedAt: _noon);
        await pumpEventQueue();

        expect(details.first, isNull);
        expect(details, contains(_detail(25)));
        expect(details.last, equals(replacement));
      });
    });

    group('saveDetail', () {
      test('keeps every field of a detail with two types and an '
          'artwork', () async {
        final detail = _detail(
          6,
          types: const [PokemonType.fire, PokemonType.flying],
          artworkUrl: Uri.parse('https://example.com/artwork/6.png'),
        );

        await database.saveDetail(detail, savedAt: _noon);

        expect(await database.watchDetail(6).first, equals(detail));
      });

      test('keeps a detail with one type and without artwork', () async {
        await database.saveDetail(_detail(25), savedAt: _noon);

        expect(await database.watchDetail(25).first, equals(_detail(25)));
      });

      test('AC-O9 keeps a real detail in a row of less than 8 KB, with the '
          'fields in use and nothing else of the response (G-D3)', () async {
        final json = jsonDecode(
          File('test/fixtures/pokemon_1.json').readAsStringSync(),
        );
        final detail = PokemonResponse.fromJson(json as Map<String, dynamic>)
            .toDetail();

        await database.saveDetail(detail, savedAt: _noon);

        final row = await database
            .customSelect('SELECT * FROM pokemon_details')
            .getSingle();
        final size = row.data.values.fold(
          0,
          (size, value) =>
              size + (value is String ? utf8.encode(value).length : 8),
        );
        expect(size, lessThan(8 * 1024));
        expect(
          row.data.keys,
          unorderedEquals([
            'id',
            'name',
            'artwork_url',
            'primary_type',
            'secondary_type',
            'height_meters',
            'weight_kilograms',
            'abilities',
            'hidden_abilities',
            'hp',
            'attack',
            'defense',
            'special_attack',
            'special_defense',
            'speed',
            'saved_at',
          ]),
        );
      });
    });

    group('detailSavedAt', () {
      test('is null for a detail that is not saved', () async {
        expect(await database.detailSavedAt(25), isNull);
      });

      test('is when the detail was saved last, to the millisecond', () async {
        await database.saveDetail(_detail(25), savedAt: _noon);
        final later = _noon.add(const Duration(hours: 30, milliseconds: 999));

        await database.saveDetail(_detail(25), savedAt: later);

        expect(await database.detailSavedAt(25), equals(later));
      });
    });

    group('useImage', () {
      test('is null for an image that is not saved', () async {
        expect(await database.useImage(_image(1), at: _noon), isNull);
      });

      test('AC-O4 returns the bytes of a saved image', () async {
        await database.saveImage(
          _image(1),
          _bytes(4),
          at: _noon,
          byteLimit: 100,
        );

        expect(
          await database.useImage(_image(1), at: _noon),
          equals(_bytes(4)),
        );
      });
    });

    group('saveImage', () {
      Future<void> saveImage(int number, int length, {required int minute}) =>
          database.saveImage(
            _image(number),
            _bytes(length),
            at: _noon.add(Duration(minutes: minute)),
            byteLimit: 100,
          );

      Future<bool> isSaved(int number) async =>
          await database.useImage(_image(number), at: _noon) != null;

      test('keeps every image while they fit in the limit', () async {
        await saveImage(1, 40, minute: 1);
        await saveImage(2, 40, minute: 2);

        await saveImage(3, 20, minute: 3);

        expect(await isSaved(1), isTrue);
        expect(await isSaved(2), isTrue);
        expect(await isSaved(3), isTrue);
      });

      test('AC-O12 deletes the image saved longest ago when the saved ones '
          'go over the limit', () async {
        await saveImage(1, 40, minute: 1);
        await saveImage(2, 40, minute: 2);

        await saveImage(3, 21, minute: 3);

        expect(await isSaved(1), isFalse);
        expect(await isSaved(2), isTrue);
        expect(await isSaved(3), isTrue);
      });

      test('AC-O12 deletes first the image that was returned longest ago, '
          'not the one that was saved first', () async {
        await saveImage(1, 40, minute: 1);
        await saveImage(2, 40, minute: 2);
        await database.useImage(
          _image(1),
          at: _noon.add(const Duration(minutes: 3)),
        );

        await saveImage(3, 21, minute: 4);

        expect(await isSaved(1), isTrue);
        expect(await isSaved(2), isFalse);
        expect(await isSaved(3), isTrue);
      });

      test('AC-O12 deletes as many images as it takes to fit in the '
          'limit', () async {
        await saveImage(1, 30, minute: 1);
        await saveImage(2, 30, minute: 2);
        await saveImage(3, 30, minute: 3);

        await saveImage(4, 60, minute: 4);

        expect(await isSaved(1), isFalse);
        expect(await isSaved(2), isFalse);
        expect(await isSaved(3), isTrue);
        expect(await isSaved(4), isTrue);
      });

      test('AC-O12 deletes first the image that was returned longest ago, '
          'also when the uses are milliseconds apart', () async {
        Future<void> save(int number, {required int millisecond}) =>
            database.saveImage(
              _image(number),
              _bytes(40),
              at: _noon.add(Duration(milliseconds: millisecond)),
              byteLimit: 100,
            );
        await save(1, millisecond: 100);
        await save(2, millisecond: 200);
        await database.useImage(
          _image(1),
          at: _noon.add(const Duration(milliseconds: 300)),
        );

        await save(3, millisecond: 400);

        expect(await isSaved(1), isTrue);
        expect(await isSaved(2), isFalse);
        expect(await isSaved(3), isTrue);
      });

      test('AC-O12 keeps the image it saves when others of the same '
          'instant have to go', () async {
        await saveImage(1, 40, minute: 1);
        await saveImage(2, 40, minute: 1);

        await saveImage(3, 40, minute: 1);

        expect(await isSaved(1), isFalse);
        expect(await isSaved(2), isTrue);
        expect(await isSaved(3), isTrue);
      });

      test('AC-O12 saves an image and makes room for it in one change: '
          'when the room cannot be made, the image is not saved', () async {
        await saveImage(1, 40, minute: 1);
        await saveImage(2, 40, minute: 2);
        statements.before = (sql) {
          if (sql.startsWith('DELETE FROM "images"')) throw StateError(sql);
        };

        await expectLater(saveImage(3, 40, minute: 3), throwsStateError);
        statements.before = null;

        expect(await isSaved(1), isTrue);
        expect(await isSaved(2), isTrue);
        expect(await isSaved(3), isFalse);
      });

      test('replaces an image that is saved again', () async {
        await saveImage(1, 40, minute: 1);

        await database.saveImage(
          _image(1),
          _bytes(60, fill: 9),
          at: _noon,
          byteLimit: 100,
        );

        expect(
          await database.useImage(_image(1), at: _noon),
          equals(_bytes(60, fill: 9)),
        );
      });
    });

    group('imageMissingSince', () {
      test('is null for an image that is not known to be missing', () async {
        expect(await database.imageMissingSince(_image(1)), isNull);
      });

      test('AC-L13 is when the server last said that the image does not '
          'exist, to the millisecond', () async {
        await database.saveMissingImage(_image(1), at: _noon);
        final later = _noon.add(const Duration(hours: 25, milliseconds: 1));

        await database.saveMissingImage(_image(1), at: later);

        expect(await database.imageMissingSince(_image(1)), equals(later));
        expect(await database.imageMissingSince(_image(2)), isNull);
      });
    });
  });
}
