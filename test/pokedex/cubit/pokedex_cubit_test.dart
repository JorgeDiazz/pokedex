import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../architecture/rules.dart';

class _FakePokemonRepository implements PokemonRepository {
  final listings = StreamController<PokedexListing>(sync: true);

  /// The pages that were asked for, in the order of the calls.
  final ensuredPages = <int>[];

  /// What the request of a page does. It answers at once until a test
  /// replaces it.
  Future<void> Function(int page) onEnsurePage = (_) async {};

  @override
  Stream<PokedexListing> watchPokedex() => listings.stream;

  @override
  Future<void> ensurePage(int page) {
    ensuredPages.add(page);
    return onEnsurePage(page);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// What the stream delivers while nothing is saved.
const _nothingSaved = PokedexListing(
  entries: [],
  hasNextPage: true,
  totalCount: null,
  openedCount: 0,
);

/// The first [count] entries of a Pokédex, with the ids from 1 on.
List<PokedexEntry> _entries(int count) => [
  for (var id = 1; id <= count; id++)
    PokedexEntry(
      id: id,
      name: 'pokemon-$id',
      spriteUrl: Uri.parse('https://sprites.test/pokemon/$id.png'),
      primaryType: null,
    ),
];

/// A listing with the first [count] entries saved.
PokedexListing _saved(
  int count, {
  bool hasNextPage = true,
  int? totalCount = 1351,
  int openedCount = 0,
}) => PokedexListing(
  entries: _entries(count),
  hasNextPage: hasNextPage,
  totalCount: totalCount,
  openedCount: openedCount,
);

/// The state of a session that asked for [pageCount] pages and shows the
/// first [count] entries.
PokedexState _shown(
  int count, {
  required int pageCount,
  PokedexStatus status = PokedexStatus.success,
  bool isLoadingPage = false,
  bool hasReachedEnd = false,
  PokedexFailure? pageFailure,
  bool isRefreshing = false,
  PokedexFailure? refreshFailure,
  int? totalCount = 1351,
}) => PokedexState(
  status: status,
  entries: _entries(count),
  pageCount: pageCount,
  isLoadingPage: isLoadingPage,
  hasReachedEnd: hasReachedEnd,
  pageFailure: pageFailure,
  isRefreshing: isRefreshing,
  refreshFailure: refreshFailure,
  totalCount: totalCount,
);

/// The first page was asked for and is on its way.
const _asked = PokedexState(pageCount: 1, isLoadingPage: true);

/// The first page was ensured and the stream has not delivered it yet.
const _ensured = PokedexState(pageCount: 1);

/// How many states opening emits: [_asked], [_ensured] and the listing.
const _opening = 3;

void main() {
  group(PokedexCubit, () {
    late _FakePokemonRepository repository;

    setUp(() {
      repository = _FakePokemonRepository();
    });

    PokedexCubit buildCubit() => PokedexCubit(repository: repository);

    /// Opens [cubit] over a Pokédex that has [listing] saved once its first
    /// page is ensured.
    Future<void> open(PokedexCubit cubit, PokedexListing listing) async {
      await cubit.open();
      repository.listings.add(listing);
    }

    /// Makes the requests of a page wait for the completer that it returns.
    Completer<void> holdPages() {
      final page = Completer<void>();
      repository.onEnsurePage = (_) => page.future;
      return page;
    }

    /// Makes the requests of a page fail with [error].
    void failPages(Object error) =>
        repository.onEnsurePage = (_) => Future.error(error);

    group('constructor', () {
      test('AC-S1 starts loading, with nothing asked for', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state, equals(const PokedexState()));
        expect(repository.ensuredPages, isEmpty);
      });

      test('AC-S2 imports only package:bloc, equatable and the domain', () {
        final sources = sourcesIn(Directory.current, ['lib/pokedex/cubit']);

        expect(sources, isNotEmpty);
        expect(importsOutside(sources, cubitImports), isEmpty);
      });
    });

    group('open', () {
      blocTest<PokedexCubit, PokedexState>(
        'AC-L5 is loading while the first page is on its way',
        setUp: holdPages,
        build: buildCubit,
        act: (cubit) {
          unawaited(cubit.open());
          repository.listings.add(_nothingSaved);
        },
        expect: () => const [_asked],
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L5 leaves loading when the page is ensured and the stream then '
        'delivers it',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.listings.add(_saved(20));
        },
        expect: () => [_asked, _ensured, _shown(20, pageCount: 1)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L5 leaves loading when the stream delivers the page and its '
        'request then ends',
        build: buildCubit,
        act: (cubit) async {
          final page = holdPages();
          final opened = cubit.open();
          repository.listings.add(_saved(20));
          page.complete();
          await opened;
        },
        expect: () => [
          _asked,
          _shown(
            20,
            pageCount: 1,
            status: PokedexStatus.loading,
            isLoadingPage: true,
          ),
          _shown(20, pageCount: 1),
        ],
      );

      for (final failure in const <PokedexFailure>[
        RequestTimeout(),
        ServerError(),
        UnexpectedResponse(),
      ]) {
        blocTest<PokedexCubit, PokedexState>(
          'AC-L6 shows why the first page failed after a '
          '${failure.runtimeType}',
          setUp: () => failPages(failure),
          build: buildCubit,
          act: (cubit) => open(cubit, _nothingSaved),
          expect: () => [
            _asked,
            PokedexState(
              status: PokedexStatus.failure,
              pageCount: 1,
              pageFailure: failure,
            ),
          ],
        );
      }

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 is empty when the first page fails for lack of connection',
        setUp: () => failPages(const NoConnection()),
        build: buildCubit,
        act: (cubit) => open(cubit, _nothingSaved),
        expect: () => const [
          _asked,
          PokedexState(
            status: PokedexStatus.empty,
            pageCount: 1,
            pageFailure: NoConnection(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 is empty when the first page is saved without entries',
        build: buildCubit,
        act: (cubit) =>
            open(cubit, _saved(0, hasNextPage: false, totalCount: 0)),
        expect: () => const [
          _asked,
          _ensured,
          PokedexState(
            status: PokedexStatus.empty,
            pageCount: 1,
            hasReachedEnd: true,
            totalCount: 0,
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 is not empty while the entries have not arrived',
        build: buildCubit,
        act: (cubit) => open(cubit, _nothingSaved),
        expect: () => const [_asked, _ensured],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 waits for the request of the first page to say it is empty',
        build: buildCubit,
        act: (cubit) async {
          final page = holdPages();
          final opened = cubit.open();
          repository.listings.add(_saved(0, hasNextPage: false, totalCount: 0));
          page.complete();
          await opened;
        },
        expect: () => const [
          _asked,
          PokedexState(
            pageCount: 1,
            isLoadingPage: true,
            hasReachedEnd: true,
            totalCount: 0,
          ),
          PokedexState(
            status: PokedexStatus.empty,
            pageCount: 1,
            hasReachedEnd: true,
            totalCount: 0,
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L15 carries the total of PokéAPI and how many were opened',
        build: buildCubit,
        act: (cubit) => open(cubit, _saved(20, openedCount: 3)),
        skip: _opening - 1,
        expect: () => [
          PokedexState(
            status: PokedexStatus.success,
            entries: _entries(20),
            pageCount: 1,
            totalCount: 1351,
            openedCount: 3,
          ),
        ],
      );
    });

    group('errors', () {
      final error = StateError('boom');

      blocTest<PokedexCubit, PokedexState>(
        'AC-N5 reports an error of a page that is not a failure, and shows '
        'an unexpected response',
        setUp: () => failPages(error),
        build: buildCubit,
        act: (cubit) => cubit.open(),
        expect: () => const [
          _asked,
          PokedexState(
            status: PokedexStatus.failure,
            pageCount: 1,
            pageFailure: UnexpectedResponse(),
          ),
        ],
        errors: () => [error],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-N5 reports an error of the stream of the listing',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          repository.listings.addError(error);
        },
        errors: () => [error],
      );
    });

    group('close', () {
      test('0005 stops listening to the listing', () async {
        final cubit = buildCubit();
        await cubit.open();

        await cubit.close();

        expect(repository.listings.hasListener, isFalse);
      });

      test('0005 emits nothing when a page arrives after it closed', () async {
        final page = holdPages();
        final cubit = buildCubit();
        final opened = cubit.open();

        await cubit.close();
        page.complete();

        await expectLater(opened, completes);
        expect(cubit.state, equals(_asked));
      });
    });
  });
}
