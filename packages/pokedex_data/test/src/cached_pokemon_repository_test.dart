import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart'
    show
        ApplyInterceptor,
        BatchedStatements,
        QueryExecutor,
        QueryInterceptor,
        TransactionExecutor;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/models/pokemon_page_response.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

const int _megabyte = 1024 * 1024;

/// The failures that say nothing of a detail or of an image that is missing.
const _failures = <PokedexFailure>[
  NoConnection(),
  RequestTimeout(),
  ServerError(),
  UnexpectedResponse(),
];

Uri _image(int number) => Uri.parse('https://example.com/images/$number.png');

/// A PokéAPI written by hand, with [total] Pokémon whose ids follow their
/// position from 1.
///
/// It keeps the requests it gets, can leave some in flight and can fail.
class _FakePokeApi implements PokeApiClient {
  /// How many Pokémon the listing has.
  int total = 45;

  /// What the names end with, to tell an answer from a later one.
  String edition = '';

  /// The types that every detail has.
  List<String> types = ['electric'];

  /// How many bytes every image has.
  int imageSize = 4;

  /// The id of the Pokémon that every detail is about, when it is not the
  /// one that was asked for.
  int? answeredId;

  /// What every request fails with, once it is no longer in flight.
  Exception? failure;

  /// Runs when a response is complete, before the client returns it.
  void Function()? onResponse;

  /// Every request that was made, as the path or the address it asked for.
  final requests = <String>[];

  final _held = <String, Completer<void>>{};

  /// Leaves the requests of [request] in flight until the function that it
  /// returns is called.
  void Function() hold(String request) {
    final gate = _held[request] = Completer<void>();
    return () {
      _held.remove(request);
      gate.complete();
    };
  }

  String name(int id) => 'pokemon-$id$edition';

  PokemonResponse pokemon(int id) => PokemonResponse(
    id: id,
    name: name(id),
    height: 4,
    weight: 60,
    types: [
      for (final type in types)
        PokemonTypeSlot(type: NamedResource(name: type)),
    ],
    abilities: const [
      PokemonAbilitySlot(
        ability: NamedResource(name: 'static'),
        isHidden: false,
      ),
    ],
    stats: const [
      PokemonStatSlot(baseStat: 35, stat: NamedResource(name: 'hp')),
      PokemonStatSlot(baseStat: 55, stat: NamedResource(name: 'attack')),
      PokemonStatSlot(baseStat: 40, stat: NamedResource(name: 'defense')),
      PokemonStatSlot(
        baseStat: 50,
        stat: NamedResource(name: 'special-attack'),
      ),
      PokemonStatSlot(
        baseStat: 50,
        stat: NamedResource(name: 'special-defense'),
      ),
      PokemonStatSlot(baseStat: 90, stat: NamedResource(name: 'speed')),
    ],
    sprites: const PokemonSprites(other: null),
  );

  /// The entries that the listing has from [first] to [last], by their ids.
  List<PokedexEntry> entries(int first, int last) => [
    for (var id = first; id <= last; id++)
      PokedexEntry(
        id: id,
        name: name(id),
        spriteUrl: spriteUrlOf(id),
        types: const [],
      ),
  ];

  @override
  Future<PokemonPageResponse> fetchPage({
    required int limit,
    required int offset,
  }) async {
    await _answer('pokemon?limit=$limit&offset=$offset');
    return PokemonPageResponse(
      count: total,
      next: offset + limit < total ? 'the next page' : null,
      results: [
        for (var id = offset + 1; id <= min(offset + limit, total); id++)
          PokemonPageResult(
            name: name(id),
            url: 'https://pokeapi.co/api/v2/pokemon/$id/',
          ),
      ],
    );
  }

  @override
  Future<PokemonResponse> fetchPokemon(
    int id, {
    CancellationSignal? cancellation,
  }) async {
    if (cancellation?.isCancelled ?? false) throw const RequestCancelled();
    await _answer('pokemon/$id', cancellation);
    return pokemon(answeredId ?? id);
  }

  @override
  Future<Uint8List> fetchImage(Uri url) async {
    await _answer('$url');
    return Uint8List(imageSize);
  }

  Future<void> _answer(
    String request, [
    CancellationSignal? cancellation,
  ]) async {
    requests.add(request);
    if (_held[request] case final gate?) {
      await Future.any([gate.future, ?cancellation?.whenCancelled]);
      if (cancellation?.isCancelled ?? false) throw const RequestCancelled();
    }
    if (failure case final failure?) throw failure;
    onResponse?.call();
  }
}

/// Lets a test see every write on its way to SQLite, and break it.
class _Writes extends QueryInterceptor {
  /// Runs before each statement that inserts. What it throws, the write
  /// fails with.
  void Function()? before;

  /// Runs when a write is done: after each statement that inserts and
  /// after the commit of a transaction.
  void Function()? after;

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    before?.call();
    final row = await executor.runInsert(statement, args);
    after?.call();
    return row;
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) async {
    before?.call();
    await executor.runBatched(statements);
    after?.call();
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    await inner.send();
    after?.call();
  }
}

void main() {
  group(CachedPokemonRepository, () {
    late _Writes writes;
    late PokedexDatabase database;
    late _FakePokeApi api;
    late DateTime now;
    late CachedPokemonRepository repository;
    late List<NetworkAttempt> attempts;
    late List<NetworkOutcome> outcomes;

    setUp(() {
      writes = _Writes();
      database = PokedexDatabase(NativeDatabase.memory().interceptWith(writes));
      addTearDown(database.close);
      api = _FakePokeApi();
      now = DateTime(2026, 12, 18, 12);
      repository = CachedPokemonRepository(
        api: api,
        database: database,
        now: () => now,
      );
      attempts = [];
      outcomes = [];
      final subscription = repository.networkAttempts.listen((attempt) {
        attempts.add(attempt);
        outcomes.add(attempt.outcome);
      });
      addTearDown(subscription.cancel);
    });

    void wait(Duration time) => now = now.add(time);

    /// Collects what [stream] emits until the test ends.
    List<T> emissionsOf<T>(Stream<T> stream) {
      final emissions = <T>[];
      final subscription = stream.listen(emissions.add);
      addTearDown(subscription.cancel);
      return emissions;
    }

    Future<PokedexListing> listing() => repository.watchPokedex().first;

    /// What [stream] emits, and the errors that reach the zone, when the
    /// table of the details is gone.
    Future<({List<T> events, List<Object> errors, List<Object> uncaught})>
    withABrokenDatabase<T>(Stream<T> Function() stream) async {
      await database.customStatement('DROP TABLE pokemon_details');
      final events = <T>[];
      final errors = <Object>[];
      final uncaught = <Object>[];
      runZonedGuarded(() {
        final subscription = stream().listen(events.add, onError: errors.add);
        addTearDown(subscription.cancel);
      }, (error, _) => uncaught.add(error));
      await pumpEventQueue();
      return (events: events, errors: errors, uncaught: uncaught);
    }

    group('watchPokedex', () {
      test('emits a listing with no entries when nothing is saved', () async {
        expect(
          await listing(),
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

      test('AC-L4 gives the saved listing, with the address of every '
          'sprite, without any request to the detail endpoint or to any '
          'other (G-D2)', () async {
        await repository.ensurePage(0);

        final saved = await listing();

        expect(saved.entries, equals(api.entries(1, 20)));
        expect(saved.entries.first.spriteUrl, equals(spriteUrlOf(1)));
        expect(api.requests, equals(['pokemon?limit=20&offset=0']));
      });

      test('G-D7 emits a page only after it is written to the '
          'database', () async {
        final release = api.hold('pokemon?limit=20&offset=0');
        final listings = emissionsOf(repository.watchPokedex());
        final ensured = repository.ensurePage(0);
        await pumpEventQueue();
        final inFlight = [...listings];
        final savedInFlight = await database.pageSavedAt(0);

        release();
        await ensured;
        await pumpEventQueue();

        expect(inFlight.map((listing) => listing.entries), equals([isEmpty]));
        expect(savedInFlight, isNull);
        expect(await database.pageSavedAt(0), equals(now));
        expect(listings.last.entries, equals(api.entries(1, 20)));
      });

      test('emits the total that PokéAPI reports and whether a page '
          'follows', () async {
        await repository.ensurePage(0);

        final saved = await listing();

        expect(saved.totalCount, equals(45));
        expect(saved.hasNextPage, isTrue);
      });

      test('AC-L11 reaches the end of the list with the page that has no '
          'page after it', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        await repository.ensurePage(2);

        final saved = await listing();

        expect(saved.entries, equals(api.entries(1, 45)));
        expect(saved.endsWithin(2), isFalse);
        expect(saved.endsWithin(3), isTrue);
      });

      test('AC-L11 takes the end of the list from the page that names no '
          'page after it, also when that page is full', () async {
        api.total = 40;
        await repository.ensurePage(0);
        final afterTheFirst = await listing();

        await repository.ensurePage(1);

        final saved = await listing();
        expect(afterTheFirst.hasNextPage, isTrue);
        expect(saved.entries, hasLength(40));
        expect(saved.hasNextPage, isFalse);
        expect(saved.endsWithin(2), isTrue);
      });

      test('AC-L7 knows that there is nothing to list when PokéAPI has no '
          'results', () async {
        api.total = 0;
        final before = await listing();

        await repository.ensurePage(0);

        expect(before.isKnownEmpty, isFalse);
        expect((await listing()).isKnownEmpty, isTrue);
      });

      test('AC-L15 marks the row of a Pokémon with its types once its '
          'detail is saved, and counts it as opened', () async {
        api.types = ['fire', 'flying'];
        await repository.ensurePage(0);
        final listings = emissionsOf(repository.watchPokedex());
        await pumpEventQueue();

        await repository.ensurePokemon(6);
        await pumpEventQueue();

        expect(listings.first.entries[5].types, isEmpty);
        expect(listings.first.openedCount, equals(0));
        expect(
          listings.last.entries[5].types,
          equals([PokemonType.fire, PokemonType.flying]),
        );
        expect(listings.last.openedCount, equals(1));
      });

      test('AC-L15 keeps the mark of a row whose saved detail went '
          'stale', () async {
        await repository.ensurePage(0);
        await repository.ensurePokemon(6);
        wait(const Duration(days: 30));

        final saved = await listing();

        expect(saved.entries[5].types, equals([PokemonType.electric]));
        expect(saved.openedCount, equals(1));
      });

      test('AC-L15 counts a Pokémon that was opened from its URL, whose '
          'entry is not saved', () async {
        await repository.ensurePokemon(10001);

        final saved = await listing();

        expect(saved.entries, isEmpty);
        expect(saved.openedCount, equals(1));
      });

      test('AC-N5 hands an error of the database to the zone, and emits no '
          'error', () async {
        final broken = await withABrokenDatabase(repository.watchPokedex);

        expect(broken.events, isEmpty);
        expect(broken.errors, isEmpty);
        expect(broken.uncaught, hasLength(1));
      });
    });

    group('ensurePage', () {
      test('AC-L1 asks for the page n with 20 entries from the offset '
          '20n', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        await repository.ensurePage(2);

        expect(
          api.requests,
          equals([
            'pokemon?limit=20&offset=0',
            'pokemon?limit=20&offset=20',
            'pokemon?limit=20&offset=40',
          ]),
        );
      });

      test('writes the entries of an absent page before it '
          'completes', () async {
        final log = <String>[];
        writes.after = () => log.add('written');

        await repository.ensurePage(0);
        log.add('completed');
        await pumpEventQueue();

        expect(log.first, equals('written'));
        expect(log.last, equals('completed'));
        expect(await database.pageSavedAt(0), equals(now));
        expect((await listing()).entries, hasLength(20));
      });

      test('AC-O5 makes no request for a page saved less than 24 hours '
          'ago (G-D5)', () async {
        await repository.ensurePage(0);
        wait(const Duration(hours: 23, minutes: 59, seconds: 59));

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(api.requests, hasLength(1));
      });

      test('AC-O5 leaves the other saved pages fresh when it asks for '
          'a page (G-D5)', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
      });

      test('AC-O5 keeps a page fresh until its 24 hours pass, to the '
          'millisecond', () async {
        wait(const Duration(milliseconds: 900));
        await repository.ensurePage(0);
        wait(
          const Duration(
            hours: 23,
            minutes: 59,
            seconds: 59,
            milliseconds: 999,
          ),
        );

        await repository.ensurePage(0);
        await pumpEventQueue();
        final beforeTheLimit = api.requests.length;
        wait(const Duration(milliseconds: 1));
        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(beforeTheLimit, equals(1));
        expect(api.requests, hasLength(2));
      });

      test('AC-O6 completes at once for a page saved 24 hours ago, which it '
          'revalidates in the background', () async {
        await repository.ensurePage(0);
        wait(const Duration(hours: 24));
        api
          ..edition = '-revalidated'
          ..hold('pokemon?limit=20&offset=0');

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
        expect((await listing()).entries.first.name, equals('pokemon-1'));
      });

      test('AC-O6 replaces a stale page with the answer of its '
          'revalidation, which the stream emits', () async {
        await repository.ensurePage(0);
        final listings = emissionsOf(repository.watchPokedex());
        wait(const Duration(hours: 24));
        api.edition = '-revalidated';

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(listings.first.entries.first.name, equals('pokemon-1'));
        expect(listings.last.entries, equals(api.entries(1, 20)));
      });

      test('AC-O6 leaves a revalidated page fresh again', () async {
        await repository.ensurePage(0);
        wait(const Duration(hours: 24));
        await repository.ensurePage(0);
        await pumpEventQueue();
        wait(const Duration(hours: 23));

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
      });

      for (final failure in _failures) {
        test('AC-O6 keeps a stale page whose revalidation fails as a '
            '${failure.runtimeType}, without telling the caller', () async {
          await repository.ensurePage(0);
          wait(const Duration(hours: 24));
          api
            ..edition = '-revalidated'
            ..failure = failure;

          await repository.ensurePage(0);
          await pumpEventQueue();

          expect(api.requests, hasLength(2));
          expect((await listing()).entries.first.name, equals('pokemon-1'));
        });
      }

      test('AC-O10 tries to revalidate a stale page again on every '
          'ensure', () async {
        await repository.ensurePage(0);
        wait(const Duration(hours: 24));
        api.failure = const NoConnection();
        await repository.ensurePage(0);
        await pumpEventQueue();
        api
          ..failure = null
          ..edition = '-revalidated';

        await repository.ensurePage(0);
        await pumpEventQueue();

        expect(api.requests, hasLength(3));
        expect((await listing()).entries, equals(api.entries(1, 20)));
      });

      test('AC-O6 ensures another page while one is revalidated, and the '
          'revalidation replaces only the entries of its page', () async {
        await repository.ensurePage(0);
        wait(const Duration(hours: 24));
        final release = api.hold('pokemon?limit=20&offset=0');
        api.edition = '-revalidated';
        await repository.ensurePage(0);

        await repository.ensurePage(1);
        final whileRevalidating = await listing();
        release();
        await pumpEventQueue();

        expect(whileRevalidating.entries, hasLength(40));
        expect(whileRevalidating.entries.first.name, equals('pokemon-1'));
        expect((await listing()).entries, equals(api.entries(1, 40)));
      });

      test('AC-O6 deletes the entries saved after a revalidated page that '
          'turns out to be the last one', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        await repository.ensurePage(2);
        wait(const Duration(hours: 24));
        api.total = 30;

        await repository.ensurePage(1);
        await pumpEventQueue();

        final saved = await listing();
        expect(saved.entries, equals(api.entries(1, 30)));
        expect(saved.hasNextPage, isFalse);
        expect(saved.totalCount, equals(30));
      });

      test('saves a page past the end of the list as a page with no '
          'entries and no page after it', () async {
        api.total = 20;
        await repository.ensurePage(0);

        await repository.ensurePage(1);
        await repository.ensurePage(1);

        final saved = await listing();
        expect(saved.entries, equals(api.entries(1, 20)));
        expect(saved.hasNextPage, isFalse);
        expect(api.requests, hasLength(2));
      });

      for (final failure in _failures) {
        test('throws the ${failure.runtimeType} of an absent page whose '
            'request fails, and writes nothing', () async {
          api.failure = failure;

          await expectLater(repository.ensurePage(0), throwsA(failure));

          expect(await database.pageSavedAt(0), isNull);
          expect((await listing()).totalCount, isNull);
        });
      }

      test('AC-N4 makes the request again after one that failed for the '
          'connection: nothing but its result counts', () async {
        api.failure = const NoConnection();
        await expectLater(
          repository.ensurePage(0),
          throwsA(const NoConnection()),
        );
        api.failure = null;

        await repository.ensurePage(0);

        expect(api.requests, hasLength(2));
        expect((await listing()).entries, hasLength(20));
      });
    });

    group('watchPokemon', () {
      test('AC-D7 emits null for a Pokémon that was never saved, and its '
          'detail when ensurePokemon wrote it', () async {
        final details = emissionsOf(repository.watchPokemon(25));
        await pumpEventQueue();
        final beforeEnsuring = [...details];

        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(beforeEnsuring, equals([null]));
        expect(details.last, equals(api.pokemon(25).toDetail()));
        expect(details.last?.spriteUrl, equals(spriteUrlOf(25)));
      });

      test('AC-D7 emits a saved detail as its first event, without any '
          'request', () async {
        await repository.ensurePokemon(25);

        final first = await repository.watchPokemon(25).first;

        expect(first, equals(api.pokemon(25).toDetail()));
        expect(api.requests, equals(['pokemon/25']));
      });

      test('emits a stale detail like a fresh one, without any '
          'request', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(days: 30));

        final first = await repository.watchPokemon(25).first;

        expect(first, equals(api.pokemon(25).toDetail()));
        expect(api.requests, hasLength(1));
      });

      test('G-D7 emits a detail only after it is written to the '
          'database', () async {
        final release = api.hold('pokemon/25');
        final details = emissionsOf(repository.watchPokemon(25));
        final ensured = repository.ensurePokemon(25);
        await pumpEventQueue();
        final inFlight = [...details];
        final savedInFlight = await database.detailSavedAt(25);

        release();
        await ensured;
        await pumpEventQueue();

        expect(inFlight, equals([null]));
        expect(savedInFlight, isNull);
        expect(await database.detailSavedAt(25), equals(now));
        expect(details.last, equals(api.pokemon(25).toDetail()));
      });

      test('AC-N5 hands an error of the database to the zone, and emits no '
          'error', () async {
        final broken = await withABrokenDatabase(
          () => repository.watchPokemon(25),
        );

        expect(broken.events, isEmpty);
        expect(broken.errors, isEmpty);
        expect(broken.uncaught, hasLength(1));
      });
    });

    group('ensurePokemon', () {
      test('writes an absent detail before it completes', () async {
        final log = <String>[];
        writes.after = () => log.add('written');

        await repository.ensurePokemon(25);
        log.add('completed');
        await pumpEventQueue();

        expect(log, equals(['written', 'completed']));
        expect(await database.detailSavedAt(25), equals(now));
        expect(api.requests, equals(['pokemon/25']));
      });

      test('AC-O5 makes no request for a detail saved less than 24 hours '
          'ago (G-D5)', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 23, minutes: 59, seconds: 59));

        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(api.requests, hasLength(1));
      });

      test('AC-O5 keeps a detail fresh until its 24 hours pass, to the '
          'millisecond', () async {
        wait(const Duration(milliseconds: 900));
        await repository.ensurePokemon(25);
        wait(
          const Duration(
            hours: 23,
            minutes: 59,
            seconds: 59,
            milliseconds: 999,
          ),
        );

        await repository.ensurePokemon(25);
        await pumpEventQueue();
        final beforeTheLimit = api.requests.length;
        wait(const Duration(milliseconds: 1));
        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(beforeTheLimit, equals(1));
        expect(api.requests, hasLength(2));
      });

      test('AC-O6 completes at once for a detail saved 24 hours ago, which '
          'it revalidates in the background', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 24));
        api
          ..edition = '-revalidated'
          ..hold('pokemon/25');

        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
        expect(
          (await repository.watchPokemon(25).first)?.name,
          equals('pokemon-25'),
        );
      });

      test('AC-O6 replaces a stale detail with the answer of its '
          'revalidation, which the stream emits and which is fresh '
          'again', () async {
        await repository.ensurePokemon(25);
        final details = emissionsOf(repository.watchPokemon(25));
        wait(const Duration(hours: 24));
        api.edition = '-revalidated';

        await repository.ensurePokemon(25);
        await pumpEventQueue();
        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(details.first?.name, equals('pokemon-25'));
        expect(details.last, equals(api.pokemon(25).toDetail()));
        expect(api.requests, hasLength(2));
      });

      for (final failure in [..._failures, const NotFound()]) {
        test('AC-O6 keeps a stale detail whose revalidation fails as a '
            '${failure.runtimeType}, without telling the caller', () async {
          await repository.ensurePokemon(25);
          wait(const Duration(hours: 24));
          api
            ..edition = '-revalidated'
            ..failure = failure;

          await repository.ensurePokemon(25);
          await pumpEventQueue();

          expect(api.requests, hasLength(2));
          expect(
            (await repository.watchPokemon(25).first)?.name,
            equals('pokemon-25'),
          );
        });
      }

      test('AC-O10 tries to revalidate a stale detail again on every '
          'ensure', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 24));
        api.failure = const NoConnection();
        await repository.ensurePokemon(25);
        await pumpEventQueue();

        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(api.requests, hasLength(3));
      });

      for (final failure in _failures) {
        test('throws the ${failure.runtimeType} of an absent detail whose '
            'request fails, and writes nothing', () async {
          api.failure = failure;

          await expectLater(repository.ensurePokemon(25), throwsA(failure));

          expect(await database.detailSavedAt(25), isNull);
        });
      }

      test('AC-D3 throws a $NotFound when no Pokémon has that id, and asks '
          'again the next time', () async {
        api.failure = const NotFound();

        await expectLater(
          repository.ensurePokemon(99999),
          throwsA(const NotFound()),
        );
        await expectLater(
          repository.ensurePokemon(99999),
          throwsA(const NotFound()),
        );

        expect(api.requests, equals(['pokemon/99999', 'pokemon/99999']));
        expect(await database.detailSavedAt(99999), isNull);
      });

      test('AC-N2 throws an $UnexpectedResponse for a detail without types, '
          'which is not saved', () async {
        api.types = [];

        await expectLater(
          repository.ensurePokemon(25),
          throwsA(const UnexpectedResponse()),
        );

        expect(await database.detailSavedAt(25), isNull);
        expect(outcomes, equals([NetworkOutcome.reached]));
      });

      test('AC-N2 throws an $UnexpectedResponse for a detail that is about '
          'another Pokémon, and saves it for neither', () async {
        api.answeredId = 1;

        await expectLater(
          repository.ensurePokemon(25),
          throwsA(const UnexpectedResponse()),
        );
        await pumpEventQueue();

        expect(await database.detailSavedAt(25), isNull);
        expect(await database.detailSavedAt(1), isNull);
        expect(outcomes, equals([NetworkOutcome.reached]));
      });

      test('AC-O6 keeps a stale detail whose revalidation answers about '
          'another Pokémon, which is not saved either', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 24));
        api.answeredId = 26;

        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
        expect(
          await repository.watchPokemon(25).first,
          equals(api.pokemon(25).toDetail()),
        );
        expect(await database.detailSavedAt(26), isNull);
      });

      test('AC-N1 makes no request and completes normally when the signal '
          'is already cancelled', () async {
        final cancellation = CancellationSignal()..cancel();

        await repository.ensurePokemon(25, cancellation: cancellation);
        await pumpEventQueue();

        expect(api.requests, isEmpty);
        expect(await database.detailSavedAt(25), isNull);
        expect(outcomes, isEmpty);
      });

      test('AC-N1 does not revalidate a stale detail when the signal is '
          'already cancelled', () async {
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 24));
        final cancellation = CancellationSignal()..cancel();

        await repository.ensurePokemon(25, cancellation: cancellation);
        await pumpEventQueue();

        expect(api.requests, hasLength(1));
      });

      test('AC-N1 abandons the request in flight of an absent detail when '
          'the signal is cancelled: it writes nothing, reports nothing and '
          'completes without a failure', () async {
        final release = api.hold('pokemon/25');
        final cancellation = CancellationSignal();
        final ensured = repository.ensurePokemon(
          25,
          cancellation: cancellation,
        );
        await pumpEventQueue();

        cancellation.cancel();
        await ensured;
        release();
        await pumpEventQueue();

        expect(api.requests, equals(['pokemon/25']));
        expect(await database.detailSavedAt(25), isNull);
        expect(outcomes, isEmpty);
      });

      test('AC-N1 abandons the revalidation in flight of a stale detail '
          'when the signal is cancelled: it writes nothing and reports '
          'nothing', () async {
        await repository.ensurePokemon(25);
        final savedAt = now;
        wait(const Duration(hours: 24));
        api
          ..edition = '-revalidated'
          ..hold('pokemon/25');
        final cancellation = CancellationSignal();
        await repository.ensurePokemon(25, cancellation: cancellation);
        await pumpEventQueue();

        cancellation.cancel();
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
        expect(await database.detailSavedAt(25), equals(savedAt));
        expect(outcomes, equals([NetworkOutcome.reached]));
      });

      test('AC-N1 writes and reports a detail whose response is complete, '
          'whatever the signal says', () async {
        final cancellation = CancellationSignal();
        api.onResponse = cancellation.cancel;

        await repository.ensurePokemon(25, cancellation: cancellation);

        expect(cancellation.isCancelled, isTrue);
        expect(await database.detailSavedAt(25), equals(now));
        expect(outcomes, equals([NetworkOutcome.reached]));
      });
    });

    group('loadImage', () {
      test('downloads an image that is not saved, saves it and returns '
          'it', () async {
        final bytes = await repository.loadImage(_image(1));

        expect(bytes, equals(Uint8List(4)));
        expect(api.requests, equals(['${_image(1)}']));
        expect(await database.useImage(_image(1), at: now), equals(bytes));
      });

      test('AC-O4 returns the bytes of a saved image without a '
          'request', () async {
        final downloaded = await repository.loadImage(_image(1));
        api.failure = const NoConnection();

        final saved = await repository.loadImage(_image(1));

        expect(saved, equals(downloaded));
        expect(api.requests, hasLength(1));
      });

      test('returns a saved image however long ago it was saved: an image '
          'never goes stale', () async {
        await repository.loadImage(_image(1));
        wait(const Duration(days: 365));

        await repository.loadImage(_image(1));

        expect(api.requests, hasLength(1));
      });

      test('AC-L13 remembers for 24 hours that an image does not exist: it '
          'throws a $NotFound without a request', () async {
        api.failure = const NotFound();
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        wait(const Duration(hours: 23, minutes: 59, seconds: 59));
        api.failure = null;

        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );

        expect(api.requests, hasLength(1));
        expect(outcomes, equals([NetworkOutcome.reached]));
      });

      test('AC-L13 remembers a missing image until its 24 hours pass, to '
          'the millisecond', () async {
        api.failure = const NotFound();
        wait(const Duration(milliseconds: 900));
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        wait(
          const Duration(
            hours: 23,
            minutes: 59,
            seconds: 59,
            milliseconds: 999,
          ),
        );

        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        final beforeTheLimit = api.requests.length;
        wait(const Duration(milliseconds: 1));
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );

        expect(beforeTheLimit, equals(1));
        expect(api.requests, hasLength(2));
      });

      test('AC-L13 asks for a missing image again 24 hours after the server '
          'said that it does not exist', () async {
        api.failure = const NotFound();
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        wait(const Duration(hours: 24));
        api.failure = null;

        final bytes = await repository.loadImage(_image(1));
        await repository.loadImage(_image(1));

        expect(bytes, equals(Uint8List(4)));
        expect(api.requests, hasLength(2));
      });

      test('AC-L13 remembers again an image that is still missing when it '
          'is asked for after the 24 hours', () async {
        api.failure = const NotFound();
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        wait(const Duration(hours: 24));
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        wait(const Duration(hours: 23));

        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );

        expect(api.requests, hasLength(2));
      });

      for (final failure in _failures) {
        test('throws the ${failure.runtimeType} of a download that fails, '
            'which is not remembered: the next call tries again', () async {
          api.failure = failure;
          await expectLater(repository.loadImage(_image(1)), throwsA(failure));
          api.failure = null;

          final bytes = await repository.loadImage(_image(1));

          expect(bytes, equals(Uint8List(4)));
          expect(api.requests, hasLength(2));
        });
      }

      test('AC-O12 keeps the saved images under 50 MB: over them, the one '
          'that was returned longest ago is deleted and has to be '
          'downloaded again', () async {
        api.imageSize = 10 * _megabyte;
        for (var number = 1; number <= 5; number++) {
          await repository.loadImage(_image(number));
          wait(const Duration(minutes: 1));
        }
        await repository.loadImage(_image(1));
        wait(const Duration(minutes: 1));
        final atTheLimit = api.requests.length;
        api.imageSize = 1;

        await repository.loadImage(_image(6));

        expect(atTheLimit, equals(5));
        for (final kept in [1, 3, 4, 5, 6]) {
          await repository.loadImage(_image(kept));
        }
        expect(api.requests, hasLength(6));
        await repository.loadImage(_image(2));
        expect(api.requests.last, equals('${_image(2)}'));
        expect(api.requests, hasLength(7));
      });
    });

    group('refresh', () {
      test('AC-L14 asks for the first page again, whatever its age, and '
          'replaces it', () async {
        await repository.ensurePage(0);
        api.edition = '-refreshed';

        await repository.refresh();

        expect(
          api.requests,
          equals(['pokemon?limit=20&offset=0', 'pokemon?limit=20&offset=0']),
        );
        expect((await listing()).entries, equals(api.entries(1, 20)));
      });

      test('waits for the request', () async {
        final release = api.hold('pokemon?limit=20&offset=0');
        var completed = false;
        final refreshed = repository.refresh().then((_) => completed = true);
        await pumpEventQueue();
        final completedInFlight = completed;

        release();
        await refreshed;

        expect(completedInFlight, isFalse);
        expect(completed, isTrue);
      });

      test('AC-L14 marks every other saved page as stale, so that each is '
          'revalidated the next time it is ensured', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        await repository.ensurePage(2);
        await repository.refresh();
        api.edition = '-revalidated';

        await repository.ensurePage(0);
        await repository.ensurePage(1);
        await pumpEventQueue();

        expect(api.requests, hasLength(5));
        expect(api.requests.last, equals('pokemon?limit=20&offset=20'));
        expect(
          (await listing()).entries.map((entry) => entry.name),
          equals([
            for (var id = 1; id <= 20; id++) 'pokemon-$id',
            for (var id = 21; id <= 40; id++) 'pokemon-$id-revalidated',
            for (var id = 41; id <= 45; id++) 'pokemon-$id',
          ]),
        );
      });

      test('AC-L14 replaces the first page and marks the others in one '
          'change', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        final listings = emissionsOf(repository.watchPokedex());
        await pumpEventQueue();
        api.edition = '-refreshed';

        await repository.refresh();
        await pumpEventQueue();

        expect(listings, hasLength(2));
        expect(listings.last.entries, hasLength(40));
        expect(listings.last.entries.first.name, equals('pokemon-1-refreshed'));
      });

      test('AC-L14 deletes the entries saved after a first page that turns '
          'out to be the last one', () async {
        await repository.ensurePage(0);
        await repository.ensurePage(1);
        api.total = 15;

        await repository.refresh();

        final saved = await listing();
        expect(saved.entries, equals(api.entries(1, 15)));
        expect(saved.hasNextPage, isFalse);
      });

      test('AC-L14 leaves the saved details and images alone', () async {
        await repository.ensurePage(0);
        await repository.ensurePokemon(4);
        await repository.loadImage(_image(4));

        await repository.refresh();
        await repository.ensurePokemon(4);
        await repository.loadImage(_image(4));

        expect(
          await repository.watchPokemon(4).first,
          equals(api.pokemon(4).toDetail()),
        );
        expect(api.requests, hasLength(4));
      });

      for (final failure in _failures) {
        test('AC-L14 throws the ${failure.runtimeType} of a refresh that '
            'fails, changes nothing saved and marks no page', () async {
          await repository.ensurePage(0);
          await repository.ensurePage(1);
          api
            ..edition = '-refreshed'
            ..failure = failure;

          await expectLater(repository.refresh(), throwsA(failure));
          api.failure = null;
          await repository.ensurePage(1);
          await pumpEventQueue();

          expect(api.requests, hasLength(3));
          expect(
            (await listing()).entries.map((entry) => entry.name),
            equals([for (var id = 1; id <= 40; id++) 'pokemon-$id']),
          );
        });
      }
    });

    group('an error of the database', () {
      final ensures = <String, Future<void> Function(PokemonRepository)>{
        'ensurePage of an absent page': (repository) =>
            repository.ensurePage(0),
        'ensurePokemon of an absent detail': (repository) =>
            repository.ensurePokemon(25),
        'refresh': (repository) => repository.refresh(),
      };

      for (final MapEntry(key: call, value: ensure) in ensures.entries) {
        test('propagates as it is from $call, whose request emits no '
            'outcome', () async {
          final error = StateError('The disk is full');
          writes.before = () => throw error;

          await expectLater(ensure(repository), throwsA(same(error)));
          await pumpEventQueue();

          expect(api.requests, hasLength(1));
          expect(outcomes, isEmpty);
        });
      }

      test('AC-N5 goes to the zone from a revalidation in the background, '
          'whose request emits no outcome', () async {
        await repository.ensurePage(0);
        await pumpEventQueue();
        outcomes.clear();
        wait(const Duration(hours: 24));
        final error = StateError('The disk is full');
        writes.before = () => throw error;
        final uncaught = <Object>[];

        await runZonedGuarded(
          () => repository.ensurePage(0),
          (error, _) => uncaught.add(error),
        );
        await pumpEventQueue();

        expect(api.requests, hasLength(2));
        expect(uncaught, equals([error]));
        expect(outcomes, isEmpty);
      });
    });

    group('networkAttempts', () {
      final requests = <String, Future<void> Function(PokemonRepository)>{
        'a page': (repository) => repository.ensurePage(0),
        'a detail': (repository) => repository.ensurePokemon(25),
        'an image': (repository) => repository.loadImage(_image(1)),
      };

      for (final MapEntry(key: what, value: request) in requests.entries) {
        test('reports the request of $what once its answer is '
            'written', () async {
          final log = <String>[];
          writes.after = () => log.add('written');
          final subscription = repository.networkAttempts.listen(
            (_) => log.add('outcome'),
          );
          addTearDown(subscription.cancel);

          await request(repository);
          await pumpEventQueue();

          expect(log.first, equals('written'));
          expect(log.last, equals('outcome'));
          expect(log.where((event) => event == 'outcome'), hasLength(1));
        });
      }

      test('AC-L13 reports the request of an image that does not exist '
          'once that is remembered', () async {
        api.failure = const NotFound();
        final log = <String>[];
        writes.after = () => log.add('written');
        final subscription = repository.networkAttempts.listen(
          (_) => log.add('outcome'),
        );
        addTearDown(subscription.cancel);

        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const NotFound()),
        );
        await pumpEventQueue();

        expect(log, equals(['written', 'outcome']));
      });

      test('AC-O1 emits that the network was reached for every request '
          'whose response arrived: a page, a detail and an image', () async {
        await repository.ensurePage(0);
        await repository.ensurePokemon(25);
        await repository.loadImage(_image(1));
        await pumpEventQueue();

        expect(
          outcomes,
          equals([
            NetworkOutcome.reached,
            NetworkOutcome.reached,
            NetworkOutcome.reached,
          ]),
        );
      });

      for (final failure in const <PokedexFailure>[
        NotFound(),
        ServerError(),
        UnexpectedResponse(),
      ]) {
        test('AC-O1 emits that the network was reached when the response '
            'made the request a ${failure.runtimeType}', () async {
          api.failure = failure;

          await expectLater(repository.ensurePokemon(25), throwsA(failure));
          await expectLater(repository.loadImage(_image(1)), throwsA(failure));
          await pumpEventQueue();

          expect(
            outcomes,
            equals([NetworkOutcome.reached, NetworkOutcome.reached]),
          );
        });
      }

      test('AC-O1 emits that there is no connection when a request that a '
          'call waits for fails as a $NoConnection', () async {
        api.failure = const NoConnection();

        await expectLater(
          repository.ensurePage(0),
          throwsA(const NoConnection()),
        );
        await expectLater(repository.refresh(), throwsA(const NoConnection()));
        await pumpEventQueue();

        expect(
          outcomes,
          equals([NetworkOutcome.noConnection, NetworkOutcome.noConnection]),
        );
      });

      test('AC-O1 emits that there is no connection when a revalidation in '
          'the background fails as a $NoConnection, which shows nowhere '
          'else', () async {
        await repository.ensurePage(0);
        await repository.ensurePokemon(25);
        wait(const Duration(hours: 24));
        api.failure = const NoConnection();

        await repository.ensurePage(0);
        await repository.ensurePokemon(25);
        await pumpEventQueue();

        expect(
          outcomes,
          equals([
            NetworkOutcome.reached,
            NetworkOutcome.reached,
            NetworkOutcome.noConnection,
            NetworkOutcome.noConnection,
          ]),
        );
      });

      test('emits nothing for a request that ran out of time', () async {
        api.failure = const RequestTimeout();

        await expectLater(
          repository.ensurePage(0),
          throwsA(const RequestTimeout()),
        );
        await expectLater(
          repository.loadImage(_image(1)),
          throwsA(const RequestTimeout()),
        );
        await pumpEventQueue();

        expect(outcomes, isEmpty);
      });

      test('emits nothing for a call that makes no request', () async {
        await repository.ensurePage(0);
        await repository.ensurePokemon(25);
        await repository.loadImage(_image(1));
        await pumpEventQueue();
        outcomes.clear();

        await repository.ensurePage(0);
        await repository.ensurePokemon(25);
        await repository.loadImage(_image(1));
        await pumpEventQueue();

        expect(outcomes, isEmpty);
      });

      test('AC-O10 says when the request that a call waits for began, '
          'which is not when it ended', () async {
        final release = api.hold('pokemon?limit=20&offset=0');
        final began = now;
        final ensured = repository.ensurePage(0);
        await pumpEventQueue();
        wait(const Duration(seconds: 7));

        release();
        await ensured;
        await pumpEventQueue();

        expect(
          attempts,
          equals([
            NetworkAttempt(outcome: NetworkOutcome.reached, startedAt: began),
          ]),
        );
      });

      test('AC-O10 says when a revalidation in the background began, also '
          'when it fails seconds later for the connection', () async {
        await repository.ensurePokemon(25);
        await pumpEventQueue();
        attempts.clear();
        wait(const Duration(hours: 24));
        final release = api.hold('pokemon/25');
        final began = now;
        await repository.ensurePokemon(25);
        await pumpEventQueue();
        wait(const Duration(seconds: 9));
        api.failure = const NoConnection();

        release();
        await pumpEventQueue();

        expect(
          attempts,
          equals([
            NetworkAttempt(
              outcome: NetworkOutcome.noConnection,
              startedAt: began,
            ),
          ]),
        );
      });

      test('AC-O10 says when the download of an image began, which is not '
          'when it ended', () async {
        final release = api.hold('${_image(1)}');
        final began = now;
        final loaded = repository.loadImage(_image(1));
        await pumpEventQueue();
        wait(const Duration(seconds: 3));

        release();
        await loaded;
        await pumpEventQueue();

        expect(
          attempts,
          equals([
            NetworkAttempt(outcome: NetworkOutcome.reached, startedAt: began),
          ]),
        );
      });

      test('gives each listener only what is emitted while it '
          'listens', () async {
        await repository.ensurePage(0);
        await pumpEventQueue();
        final late = emissionsOf(repository.networkAttempts);
        api.failure = const NoConnection();

        await expectLater(
          repository.ensurePage(1),
          throwsA(const NoConnection()),
        );
        await pumpEventQueue();

        expect(
          outcomes,
          equals([NetworkOutcome.reached, NetworkOutcome.noConnection]),
        );
        expect(
          late.map((attempt) => attempt.outcome),
          equals([NetworkOutcome.noConnection]),
        );
      });
    });

    group('over HTTP', () {
      late List<Uri> requests;

      /// A repository whose client asks [server] instead of PokéAPI.
      CachedPokemonRepository over(MockClientStreamHandler server) =>
          CachedPokemonRepository(
            api: PokeApiClient(
              httpClient: MockClient.streaming((request, body) {
                requests.add(request.url);
                return server(request, body);
              }),
            ),
            database: database,
            now: () => now,
          );

      http.StreamedResponse fixture(String name) =>
          http.StreamedResponse(File('test/fixtures/$name').openRead(), 200);

      setUp(() => requests = []);

      test('AC-L1 saves the first page of 20 Pokémon with a single request '
          'to GET /pokemon?limit=20&offset=0', () async {
        final repository = over((_, _) async => fixture('page_0.json'));

        await repository.ensurePage(0);

        final saved = await repository.watchPokedex().first;
        expect(
          requests,
          equals([
            Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=20&offset=0'),
          ]),
        );
        expect(saved.entries, hasLength(20));
        expect(saved.entries.first.name, equals('bulbasaur'));
        expect(saved.totalCount, equals(1351));
      });

      test('AC-L3 lists deoxys-attack with the id 10001 of its URL', () async {
        final repository = over((_, _) async => fixture('page_1020.json'));

        await repository.ensurePage(51);

        final saved = await repository.watchPokedex().first;
        expect(
          saved.entries[5],
          equals(
            PokedexEntry(
              id: 10001,
              name: 'deoxys-attack',
              spriteUrl: Uri.parse(
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
                'sprites/pokemon/10001.png',
              ),
              types: const [],
            ),
          ),
        );
      });

      test('AC-D1 saves the detail that GET /pokemon/{id} answers, with its '
          'measures in meters and kilograms', () async {
        final repository = over((_, _) async => fixture('pokemon_1.json'));

        await repository.ensurePokemon(1);

        final saved = await repository.watchPokemon(1).first;
        expect(
          requests,
          equals([Uri.parse('https://pokeapi.co/api/v2/pokemon/1')]),
        );
        expect(
          saved,
          equals(
            PokemonDetail(
              id: 1,
              name: 'bulbasaur',
              spriteUrl: spriteUrlOf(1),
              artworkUrl: Uri.parse(
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
                'sprites/pokemon/other/official-artwork/1.png',
              ),
              types: const [PokemonType.grass, PokemonType.poison],
              heightMeters: 0.7,
              weightKilograms: 6.9,
              abilities: const [
                PokemonAbility(name: 'overgrow', isHidden: false),
                PokemonAbility(name: 'chlorophyll', isHidden: true),
              ],
              stats: const PokemonStats(
                hp: 45,
                attack: 49,
                defense: 49,
                specialAttack: 65,
                specialDefense: 65,
                speed: 45,
              ),
            ),
          ),
        );
      });

      test('AC-N1 aborts the request of a detail as soon as the signal is '
          'cancelled, which is what leaving a detail does', () {
        fakeAsync((async) {
          var aborted = false;
          final repository = over((request, _) async {
            await (request as http.Abortable).abortTrigger;
            aborted = true;
            throw http.RequestAbortedException(request.url);
          });
          final cancellation = CancellationSignal();
          var completed = false;
          unawaited(
            repository
                .ensurePokemon(1, cancellation: cancellation)
                .then((_) => completed = true),
          );
          async.flushMicrotasks();
          final inFlight = (requests: [...requests], completed: completed);

          cancellation.cancel();
          async.flushMicrotasks();

          expect(inFlight.requests, hasLength(1));
          expect(inFlight.completed, isFalse);
          expect(completed, isTrue);
          expect(aborted, isTrue);
          expect(async.elapsed, equals(Duration.zero));
          Object? savedAt = 'not read yet';
          unawaited(database.detailSavedAt(1).then((at) => savedAt = at));
          async.flushMicrotasks();
          expect(savedAt, isNull);
        });
      });
    });
  });
}
