import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../architecture/rules.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  /// What the system reports to whoever starts listening, before `listen`
  /// returns, as a system that already knows its status. Nothing while it
  /// is `null`.
  ConnectionStatus? current;

  /// What the system reports afterwards, delivered as it is added.
  late final StreamController<ConnectionStatus> statuses =
      StreamController.broadcast(
        sync: true,
        onListen: () {
          if (current case final status?) statuses.add(status);
        },
      );

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

class _FakePokemonRepository implements PokemonRepository {
  final listings = StreamController<PokedexListing>(sync: true);

  /// The pages that were asked for, in the order of the calls.
  final ensuredPages = <int>[];

  /// How many times a refresh was asked for.
  int refreshCount = 0;

  /// Every request in the order of the calls: the number of a page, or
  /// [_refresh] for a refresh.
  final requests = <Object>[];

  /// What the request of a page does. It answers at once until a test
  /// replaces it.
  Future<void> Function(int page) onEnsurePage = (_) async {};

  /// What the request of a refresh does. It answers at once until a test
  /// replaces it.
  Future<void> Function() onRefresh = () async {};

  @override
  Stream<PokedexListing> watchPokedex() => listings.stream;

  @override
  Future<void> ensurePage(int page) {
    ensuredPages.add(page);
    requests.add(page);
    return onEnsurePage(page);
  }

  @override
  Future<void> refresh() {
    refreshCount++;
    requests.add(_refresh);
    return onRefresh();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// How the log of the fake repository names a refresh.
const _refresh = 'refresh';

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
    late _FakeConnectionMonitor monitor;
    late _FakePokemonRepository repository;

    setUp(() {
      monitor = _FakeConnectionMonitor();
      repository = _FakePokemonRepository();
    });

    PokedexCubit buildCubit() =>
        PokedexCubit(repository: repository, connectionMonitor: monitor);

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

    /// Makes the requests of a page answer at once again.
    void answerPages() => repository.onEnsurePage = (_) async {};

    /// Makes the next request of a page fail with [error], and the ones
    /// after it answer at once.
    void failPagesOnce(Object error) => repository.onEnsurePage = (_) {
      answerPages();
      return Future.error(error);
    };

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

      blocTest<PokedexCubit, PokedexState>(
        'AC-N4 asks for the first page although the system reports no '
        'network',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await cubit.open();
        },
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );
    });

    group('loadNextPage', () {
      blocTest<PokedexCubit, PokedexState>(
        'AC-L8 asks for the next page, which is loading until it arrives',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          repository.listings.add(_saved(40));
          page.complete();
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(40, pageCount: 2, isLoadingPage: true),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 asks only once while the page is on its way',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          holdPages();
          unawaited(cubit.loadNextPage());
          await cubit.loadNextPage();
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [_shown(20, pageCount: 2, isLoadingPage: true)],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 asks for nothing while the first page is on its way',
        setUp: holdPages,
        build: buildCubit,
        act: (cubit) async {
          unawaited(cubit.open());
          await cubit.loadNextPage();
        },
        expect: () => const [_asked],
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 keeps the entries and says why the page failed',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          failPages(const ServerError());
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2, pageFailure: const ServerError()),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L12 asks for one page more on every call, until the list ends',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          await cubit.loadNextPage();
          repository.listings.add(_saved(40));
          await cubit.loadNextPage();
          repository.listings.add(_saved(45, hasNextPage: false));
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
          _shown(40, pageCount: 2),
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
          _shown(45, pageCount: 3, hasReachedEnd: true),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 2])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L12 asks for nothing more after a page failed, by itself',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          failPages(const RequestTimeout());
          await cubit.loadNextPage();
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2, pageFailure: const RequestTimeout()),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 marks the end of the list and asks for no more pages',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(15, hasNextPage: false, totalCount: 15));
          await cubit.loadNextPage();
        },
        skip: _opening - 1,
        expect: () => [
          _shown(15, pageCount: 1, hasReachedEnd: true, totalCount: 15),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for no more pages after a last page that is full',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          await cubit.loadNextPage();
          repository.listings.add(_saved(40, hasNextPage: false));
          await cubit.loadNextPage();
        },
        skip: _opening + 2,
        expect: () => [_shown(40, pageCount: 2, hasReachedEnd: true)],
        verify: (_) => expect(repository.requests, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 entries saved beyond the pages asked for are not the end',
        build: buildCubit,
        act: (cubit) => open(cubit, _saved(45, hasNextPage: false)),
        skip: _opening - 1,
        expect: () => [_shown(20, pageCount: 1)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for no page while the last one has not arrived, when '
        'its request ends before the stream delivers it',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          await cubit.loadNextPage();
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for the next page once the stream delivers the last '
        'one, after its request ended',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          await cubit.loadNextPage();
          repository.listings.add(_saved(40));
          await cubit.loadNextPage();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2),
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 2])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for the next page once the request of the last one '
        'ends, after the stream delivered it',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          repository.listings.add(_saved(40));
          await cubit.loadNextPage();
          expect(repository.ensuredPages, equals([0, 1]));
          page.complete();
          await loaded;
          answerPages();
          await cubit.loadNextPage();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2),
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 2])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for no page past the end, when the request of the last '
        'page ends before the stream delivers it',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          await cubit.loadNextPage();
          await cubit.loadNextPage();
          repository.listings.add(_saved(30, hasNextPage: false));
          await cubit.loadNextPage();
        },
        skip: _opening + 2,
        expect: () => [_shown(30, pageCount: 2, hasReachedEnd: true)],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        '0005 asks for no page before the listing is opened',
        build: buildCubit,
        act: (cubit) => cubit.loadNextPage(),
        expect: () => const <PokedexState>[],
        verify: (_) => expect(repository.ensuredPages, isEmpty),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O1 shows every page saved before as it is asked for',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(45, hasNextPage: false));
          await cubit.loadNextPage();
          await cubit.loadNextPage();
        },
        skip: _opening,
        expect: () => [
          _shown(40, pageCount: 2, isLoadingPage: true),
          _shown(40, pageCount: 2),
          _shown(45, pageCount: 3, isLoadingPage: true, hasReachedEnd: true),
          _shown(45, pageCount: 3, hasReachedEnd: true),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O8 keeps what is saved and says that going on needs a '
        'connection',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          failPages(const NoConnection());
          await cubit.loadNextPage();
        },
        skip: _opening + 1,
        expect: () => [
          _shown(20, pageCount: 2, pageFailure: const NoConnection()),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O6 follows the entries that a revalidation replaces while a '
        'page is on its way',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          holdPages();
          unawaited(cubit.loadNextPage());
          repository.listings.add(_saved(15, hasNextPage: false));
        },
        skip: _opening + 1,
        expect: () => [
          _shown(15, pageCount: 2, isLoadingPage: true, hasReachedEnd: true),
        ],
      );
    });

    group('retry', () {
      blocTest<PokedexCubit, PokedexState>(
        'AC-L6 asks for the first page again, loading until it arrives',
        build: buildCubit,
        act: (cubit) async {
          failPages(const ServerError());
          await cubit.open();
          answerPages();
          await cubit.retry();
          repository.listings.add(_saved(20));
        },
        skip: 2,
        expect: () => [_asked, _ensured, _shown(20, pageCount: 1)],
        verify: (_) => expect(repository.ensuredPages, equals([0, 0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 asks again only for the page that failed',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          failPages(const ServerError());
          await cubit.loadNextPage();
          answerPages();
          await cubit.retry();
          repository.listings.add(_saved(40));
        },
        skip: _opening + 2,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 asks for nothing while the page is on its way',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          holdPages();
          unawaited(cubit.loadNextPage());
          unawaited(cubit.retry());
        },
        verify: (_) => expect(repository.ensuredPages, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-N4 asks again although the system reports no network (G-D6)',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          failPages(const NoConnection());
          await cubit.loadNextPage();
          await cubit.retry();
        },
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-N4 asks again from the empty state although the system reports '
        'no network (G-D6)',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          failPages(const NoConnection());
          await cubit.open();
          await cubit.retry();
        },
        verify: (_) => expect(repository.refreshCount, equals(1)),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 asks for the first page again whatever its age, from the '
        'state of a Pokédex without entries',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(0, hasNextPage: false, totalCount: 0));
          await cubit.retry();
          repository.listings.add(_saved(20));
        },
        skip: _opening,
        expect: () => [
          const PokedexState(
            pageCount: 1,
            isLoadingPage: true,
            hasReachedEnd: true,
            totalCount: 0,
          ),
          const PokedexState(
            status: PokedexStatus.empty,
            pageCount: 1,
            hasReachedEnd: true,
            totalCount: 0,
          ),
          _shown(20, pageCount: 1),
        ],
        verify: (_) {
          expect(repository.refreshCount, equals(1));
          expect(repository.ensuredPages, equals([0]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 stays empty when the retry fails for lack of connection too',
        build: buildCubit,
        act: (cubit) async {
          failPages(const NoConnection());
          await cubit.open();
          repository.onRefresh = () => Future.error(const NoConnection());
          await cubit.retry();
        },
        skip: 2,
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
        'AC-L6 shows the failure when the retry from the empty state fails '
        'for another reason',
        build: buildCubit,
        act: (cubit) async {
          failPages(const NoConnection());
          await cubit.open();
          repository.onRefresh = () => Future.error(const ServerError());
          await cubit.retry();
        },
        skip: 2,
        expect: () => const [
          _asked,
          PokedexState(
            status: PokedexStatus.failure,
            pageCount: 1,
            pageFailure: ServerError(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 goes back to one page asked for when it retries the empty '
        'state',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          repository.listings.add(_saved(0, hasNextPage: false, totalCount: 0));
          await cubit.retry();
        },
        skip: _opening + 2,
        expect: () => const [
          PokedexState(
            status: PokedexStatus.empty,
            pageCount: 2,
            hasReachedEnd: true,
            totalCount: 0,
          ),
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
        verify: (_) => expect(repository.requests, equals([0, 1, _refresh])),
      );

      blocTest<PokedexCubit, PokedexState>(
        '0005 asks for nothing before the listing is opened',
        build: buildCubit,
        act: (cubit) => cubit.retry(),
        expect: () => const <PokedexState>[],
        verify: (_) {
          expect(repository.ensuredPages, isEmpty);
          expect(repository.refreshCount, equals(0));
        },
      );
    });

    group('connection coming back', () {
      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 ensures again every page asked for, in order, with nothing '
        'new to show',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(60));
          await cubit.loadNextPage();
          await cubit.loadNextPage();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: _opening + 4,
        expect: () => const <PokedexState>[],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 2, 0, 1, 2]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks again for the page that failed for lack of connection',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          failPages(const NoConnection());
          await cubit.loadNextPage();
          answerPages();
          monitor.statuses.add(ConnectionStatus.online);
          await pumpEventQueue();
          repository.listings.add(_saved(40));
        },
        skip: _opening + 1,
        expect: () => [
          _shown(20, pageCount: 2, pageFailure: const NoConnection()),
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks again for the first page that left the screen empty',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          failPages(const NoConnection());
          await cubit.open();
          answerPages();
          monitor.statuses.add(ConnectionStatus.online);
          await pumpEventQueue();
          repository.listings.add(_saved(20));
        },
        skip: 2,
        expect: () => [_asked, _ensured, _shown(20, pageCount: 1)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 a first report of a network is not the connection coming '
        'back',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          monitor.statuses.add(ConnectionStatus.online);
        },
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks for nothing when the connection is lost',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          monitor.statuses
            ..add(ConnectionStatus.online)
            ..add(ConnectionStatus.offline);
        },
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks again for a page that fails for lack of connection '
        'when the connection came back while it was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          expect(repository.requests, equals([0, 1]));
          answerPages();
          page.completeError(const NoConnection());
          await loaded;
          repository.listings.add(_saved(40));
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 1, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks again once for every time the connection came back '
        'while the page was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final first = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          final second = holdPages();
          first.completeError(const NoConnection());
          await pumpEventQueue();
          expect(repository.requests, equals([0, 1, 1]));
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          answerPages();
          second.completeError(const NoConnection());
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 1, 1, 0, 1]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 ensures the pages again when the connection came back '
        'while a page was on its way, and that page then arrived',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          answerPages();
          page.complete();
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 asks again for a first page that fails for lack of '
        'connection when the connection came back while it was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          final page = holdPages();
          final opened = cubit.open();
          monitor.statuses.add(ConnectionStatus.online);
          answerPages();
          page.completeError(const NoConnection());
          await opened;
          repository.listings.add(_saved(20));
        },
        expect: () => [_asked, _ensured, _shown(20, pageCount: 1)],
        verify: (_) => expect(repository.requests, equals([0, 0, 0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O8 says that going on needs a connection when the page fails '
        'again, and asks for nothing more',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          failPagesOnce(const NoConnection());
          page.completeError(const NoConnection());
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2, pageFailure: const NoConnection()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 keeps a failure that is not about the connection, without '
        'asking again, and ensures the pages before it again',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          answerPages();
          page.completeError(const ServerError());
          await loaded;
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3, pageFailure: const ServerError()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 2, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 leaves a page that failed for another reason as it is, and '
        'ensures the pages before it again',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          failPages(const ServerError());
          await cubit.loadNextPage();
          answerPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: _opening + 3,
        expect: () => [
          _shown(40, pageCount: 3, pageFailure: const ServerError()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 2, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L6 asks for nothing when the first page failed for another '
        'reason',
        build: buildCubit,
        act: (cubit) async {
          failPages(const ServerError());
          await cubit.open();
          answerPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: 1,
        expect: () => const [
          PokedexState(
            status: PokedexStatus.failure,
            pageCount: 1,
            pageFailure: ServerError(),
          ),
        ],
        verify: (_) => expect(repository.requests, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 shows the failure of a later page that fails for lack of '
        'connection, when the connection came back before it was asked for',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(40));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          answerPages();
          page.complete();
          await loaded;
          failPagesOnce(const NoConnection());
          await cubit.loadNextPage();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3, pageFailure: const NoConnection()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 0, 1, 2])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L12 a screen that asks for the next page on every state gets it '
        'after the connection came back while a page was on its way',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          final screen = cubit.stream.listen(
            (_) => unawaited(cubit.loadNextPage()),
          );
          monitor.statuses.add(ConnectionStatus.online);
          repository.listings.add(_saved(40));
          answerPages();
          page.complete();
          await loaded;
          await pumpEventQueue();
          await screen.cancel();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2),
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 0, 1, 2]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L12 asks for the next page that was asked for while the pages '
        'were ensured again, once the stream delivered the last one',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);
          final pass = holdPages();
          page.complete();
          await pumpEventQueue();
          expect(repository.requests, equals([0, 1, 0]));
          await cubit.loadNextPage();
          repository.listings.add(_saved(40));
          answerPages();
          pass.complete();
          await loaded;
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2),
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 0, 1, 2]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 ensures the pages again, for a connection that came back '
        'once more, before it asks for the next page that was kept',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final pass = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          await cubit.loadNextPage();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          answerPages();
          pass.complete();
          await pumpEventQueue();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 3, isLoadingPage: true),
          _shown(40, pageCount: 3),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 0, 1, 0, 1, 2]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L12 asks for one page, and not for the ones after it, for the '
        'next page that was kept',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(80));
          await cubit.loadNextPage();
          final pass = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          await cubit.loadNextPage();
          answerPages();
          pass.complete();
          await pumpEventQueue();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(60, pageCount: 3, isLoadingPage: true),
          _shown(60, pageCount: 3),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 0, 1, 2])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L11 asks for no page kept while the pages were ensured again '
        'when the list ended meanwhile',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final pass = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          await cubit.loadNextPage();
          repository.listings.add(_saved(40, hasNextPage: false));
          answerPages();
          pass.complete();
          await pumpEventQueue();
        },
        skip: _opening + 2,
        expect: () => [_shown(40, pageCount: 2, hasReachedEnd: true)],
        verify: (_) => expect(repository.requests, equals([0, 1, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 keeps no next page asked for while a page is on its way',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(60));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          await cubit.loadNextPage();
          answerPages();
          page.complete();
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(40, pageCount: 2, isLoadingPage: true),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 ignores a retry made while the pages are ensured again',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          failPages(const ServerError());
          await cubit.loadNextPage();
          final pass = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          unawaited(cubit.retry());
          answerPages();
          pass.complete();
          await pumpEventQueue();
        },
        skip: _opening + 3,
        expect: () => [
          _shown(40, pageCount: 3, pageFailure: const ServerError()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 2, 0, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 a refresh asked for while the pages are ensured again shows '
        'at once, runs next and drops the next page that was kept',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final pass = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          await cubit.loadNextPage();
          await cubit.refresh();
          answerPages();
          pass.complete();
          await pumpEventQueue();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, 0, 1, _refresh]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L10 shows the failure of a page that fails while the pages are '
        'ensured again',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          failPagesOnce(const ServerError());
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2, pageFailure: const ServerError()),
        ],
        verify: (_) => expect(repository.requests, equals([0, 1, 0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L7 repeats the retry of the empty state as it is, whatever the '
        'age of the first page',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          failPages(const NoConnection());
          await cubit.open();
          answerPages();
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final retried = cubit.retry();
          monitor.statuses.add(ConnectionStatus.online);
          repository.onRefresh = () async {};
          answer.completeError(const NoConnection());
          await retried;
          repository.listings.add(_saved(20));
        },
        skip: 2,
        expect: () => [_asked, _ensured, _shown(20, pageCount: 1)],
        verify: (_) {
          expect(repository.requests, equals([0, _refresh, _refresh, 0]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-O10 refreshes again when the refresh fails for lack of '
        'connection and the connection came back while it ran',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final refreshed = cubit.refresh();
          monitor.statuses.add(ConnectionStatus.online);
          repository.onRefresh = () async {};
          answer.completeError(const NoConnection());
          await refreshed;
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, _refresh, _refresh, 0]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 says why the refresh failed when it fails again, and asks '
        'for nothing more',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final refreshed = cubit.refresh();
          monitor.statuses.add(ConnectionStatus.online);
          repository.onRefresh = () {
            repository.onRefresh = () async {};
            return Future.error(const NoConnection());
          };
          answer.completeError(const NoConnection());
          await refreshed;
        },
        skip: _opening + 2,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(40, pageCount: 2, refreshFailure: const NoConnection()),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, _refresh, _refresh]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 forgets the failure of a refresh that shows, without '
        'refreshing again',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          repository.onRefresh = () => Future.error(const NoConnection());
          await cubit.refresh();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: _opening + 3,
        expect: () => [
          _shown(40, pageCount: 2, refreshFailure: const NoConnection()),
          _shown(40, pageCount: 2),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, _refresh, 0, 1]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 forgets the failure of a refresh as soon as the connection '
        'comes back, also while a page is on its way',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          repository.onRefresh = () => Future.error(const ServerError());
          await cubit.refresh();
          holdPages();
          unawaited(cubit.loadNextPage());
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
        },
        skip: _opening + 1,
        expect: () => [
          _shown(20, pageCount: 1, refreshFailure: const ServerError()),
          _shown(
            20,
            pageCount: 2,
            isLoadingPage: true,
            refreshFailure: const ServerError(),
          ),
          _shown(20, pageCount: 2, isLoadingPage: true),
        ],
      );
    });

    group('refresh', () {
      /// Opens [cubit] with two pages asked for and shown. Emits five
      /// states.
      Future<void> openTwoPages(PokedexCubit cubit) async {
        await open(cubit, _saved(40));
        await cubit.loadNextPage();
      }

      const twoPages = _opening + 2;

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 asks for the first page again and goes back to one page',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final refreshed = cubit.refresh();
          answer.complete();
          await refreshed;
        },
        skip: twoPages,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
        verify: (_) {
          expect(repository.refreshCount, equals(1));
          expect(repository.ensuredPages, equals([0, 1]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 shows the other saved pages again as they are asked for',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          await cubit.refresh();
          await cubit.loadNextPage();
        },
        skip: twoPages + 2,
        expect: () => [
          _shown(40, pageCount: 2, isLoadingPage: true),
          _shown(40, pageCount: 2),
        ],
        verify: (_) => expect(repository.ensuredPages, equals([0, 1, 1])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 changes nothing and says why when it fails',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          repository.onRefresh = () async => throw const RequestTimeout();
          await cubit.refresh();
        },
        skip: twoPages,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(40, pageCount: 2, refreshFailure: const RequestTimeout()),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 forgets the failure of the last refresh when another starts',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          repository.onRefresh = () async => throw const RequestTimeout();
          await cubit.refresh();
          repository.onRefresh = () async {};
          await cubit.refresh();
        },
        skip: twoPages + 2,
        expect: () => [
          _shown(40, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 leaves no failure of a page behind',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          failPages(const ServerError());
          await cubit.loadNextPage();
          await cubit.refresh();
        },
        skip: _opening + 2,
        expect: () => [
          _shown(
            20,
            pageCount: 2,
            pageFailure: const ServerError(),
            isRefreshing: true,
          ),
          _shown(20, pageCount: 1),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 asks only once while it refreshes',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          repository.onRefresh = () => Completer<void>().future;
          unawaited(cubit.refresh());
          await cubit.refresh();
        },
        verify: (_) => expect(repository.refreshCount, equals(1)),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 a refresh asked for while another runs adds no refresh',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final refreshed = cubit.refresh();
          await cubit.refresh();
          repository.onRefresh = () async {};
          answer.complete();
          await refreshed;
        },
        verify: (_) => expect(repository.refreshCount, equals(1)),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 a refresh asked for while a page is on its way shows at '
        'once and runs when that page ends',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          await cubit.refresh();
          await cubit.refresh();
          expect(repository.refreshCount, equals(0));
          page.complete();
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2, isLoadingPage: true, isRefreshing: true),
          _shown(20, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
        verify: (_) => expect(repository.refreshCount, equals(1)),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 a refresh asked for while the first page is on its way runs '
        'when that page fails',
        build: buildCubit,
        act: (cubit) async {
          final page = holdPages();
          final opened = cubit.open();
          await cubit.refresh();
          page.completeError(const ServerError());
          await opened;
          repository.listings.add(_saved(20));
        },
        expect: () => [
          _asked,
          const PokedexState(
            pageCount: 1,
            isLoadingPage: true,
            isRefreshing: true,
          ),
          const PokedexState(
            status: PokedexStatus.failure,
            pageCount: 1,
            pageFailure: ServerError(),
            isRefreshing: true,
          ),
          _ensured,
          _shown(20, pageCount: 1),
        ],
        verify: (_) => expect(repository.refreshCount, equals(1)),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L14 a refresh that waited runs before the pages are ensured '
        'again for a connection that came back meanwhile',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          await cubit.refresh();
          monitor.statuses.add(ConnectionStatus.online);
          answerPages();
          page.complete();
          await loaded;
        },
        skip: _opening,
        expect: () => [
          _shown(20, pageCount: 2, isLoadingPage: true),
          _shown(20, pageCount: 2, isLoadingPage: true, isRefreshing: true),
          _shown(20, pageCount: 2, isRefreshing: true),
          _shown(20, pageCount: 1),
        ],
        verify: (_) {
          expect(repository.requests, equals([0, 1, _refresh, 0]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 asks for no page while it refreshes',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          repository.onRefresh = () => Completer<void>().future;
          unawaited(cubit.refresh());
          await cubit.loadNextPage();
          await cubit.retry();
        },
        verify: (_) => expect(repository.ensuredPages, equals([0])),
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-L9 keeps no next page asked for while it refreshes',
        build: buildCubit,
        act: (cubit) async {
          await openTwoPages(cubit);
          final answer = Completer<void>();
          repository.onRefresh = () => answer.future;
          final refreshed = cubit.refresh();
          await cubit.loadNextPage();
          answer.complete();
          await refreshed;
        },
        verify: (_) {
          expect(repository.requests, equals([0, 1, _refresh]));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'AC-N4 refreshes although the system reports no network',
        build: buildCubit,
        act: (cubit) async {
          monitor.current = ConnectionStatus.offline;
          await open(cubit, _saved(20));
          await cubit.refresh();
        },
        verify: (_) => expect(repository.refreshCount, equals(1)),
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
        'AC-N5 reports an error of a refresh that is not a failure, and '
        'shows an unexpected response',
        build: buildCubit,
        act: (cubit) async {
          await open(cubit, _saved(20));
          repository.onRefresh = () => Future.error(error);
          await cubit.refresh();
        },
        skip: _opening + 1,
        expect: () => [
          _shown(20, pageCount: 1, refreshFailure: const UnexpectedResponse()),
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

      blocTest<PokedexCubit, PokedexState>(
        'AC-N5 reports an error of the reports of the system',
        build: buildCubit,
        act: (cubit) async {
          await cubit.open();
          monitor.statuses.addError(error);
        },
        errors: () => [error],
      );
    });

    group('close', () {
      test('0005 stops listening to the listing and to the system', () async {
        final cubit = buildCubit();
        await cubit.open();

        await cubit.close();

        expect(repository.listings.hasListener, isFalse);
        expect(monitor.statuses.hasListener, isFalse);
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

      test(
        '0005 asks for nothing and emits nothing once it is closed',
        () async {
          final cubit = buildCubit();
          await open(cubit, _saved(20));
          await cubit.close();

          await cubit.loadNextPage();
          await cubit.retry();
          await cubit.refresh();

          expect(repository.requests, equals([0]));
          expect(cubit.state, equals(_shown(20, pageCount: 1)));
        },
      );

      test('0005 accepts no refresh once it closed while a page was on its '
          'way', () async {
        final cubit = buildCubit();
        await open(cubit, _saved(20));
        final page = holdPages();
        final loaded = cubit.loadNextPage();
        await cubit.close();

        await cubit.refresh();
        page.complete();

        await expectLater(loaded, completes);
        expect(cubit.state.isRefreshing, isFalse);
        expect(repository.requests, equals([0, 1]));
      });

      test(
        '0005 does not run a refresh that waited once it is closed',
        () async {
          final cubit = buildCubit();
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          await cubit.refresh();

          await cubit.close();
          page.complete();

          await expectLater(loaded, completes);
          expect(repository.requests, equals([0, 1]));
        },
      );

      test(
        '0005 does not ask again for what fails once it is closed',
        () async {
          monitor.current = ConnectionStatus.offline;
          final cubit = buildCubit();
          await open(cubit, _saved(20));
          final page = holdPages();
          final loaded = cubit.loadNextPage();
          monitor.statuses.add(ConnectionStatus.online);

          await cubit.close();
          answerPages();
          page.completeError(const NoConnection());

          await expectLater(loaded, completes);
          expect(repository.requests, equals([0, 1]));
        },
      );

      test('0005 does not ask again for what fails as it closes', () async {
        monitor.current = ConnectionStatus.offline;
        final cubit = buildCubit();
        await open(cubit, _saved(20));
        final page = holdPages();
        final loaded = cubit.loadNextPage();
        monitor.statuses.add(ConnectionStatus.online);

        answerPages();
        page.completeError(const NoConnection());
        await cubit.close();

        await expectLater(loaded, completes);
        expect(repository.requests, equals([0, 1]));
      });

      test('0005 stops ensuring the pages again when it closes', () async {
        final cubit = buildCubit();
        await open(cubit, _saved(60));
        await cubit.loadNextPage();
        await cubit.loadNextPage();
        final page = holdPages();
        monitor.statuses
          ..add(ConnectionStatus.offline)
          ..add(ConnectionStatus.online);
        expect(repository.requests, equals([0, 1, 2, 0]));

        await cubit.close();
        answerPages();
        page.complete();
        await pumpEventQueue();

        expect(repository.requests, equals([0, 1, 2, 0]));
      });

      test(
        '0005 stops asking again for a page that failed when it closes',
        () async {
          final cubit = buildCubit();
          await open(cubit, _saved(40));
          await cubit.loadNextPage();
          failPages(const NoConnection());
          await cubit.loadNextPage();
          final page = holdPages();
          monitor.statuses
            ..add(ConnectionStatus.offline)
            ..add(ConnectionStatus.online);
          expect(repository.requests, equals([0, 1, 2, 0]));

          await cubit.close();
          answerPages();
          page.complete();
          await pumpEventQueue();

          expect(repository.requests, equals([0, 1, 2, 0]));
        },
      );

      test('0005 does not ensure the pages again once it is closed', () async {
        monitor.current = ConnectionStatus.offline;
        final cubit = buildCubit();
        await open(cubit, _saved(20));
        final page = holdPages();
        final loaded = cubit.loadNextPage();
        monitor.statuses.add(ConnectionStatus.online);

        await cubit.close();
        page.complete();

        await expectLater(loaded, completes);
        expect(repository.requests, equals([0, 1]));
      });

      test('0005 emits nothing when a refresh ends after it closed', () async {
        final answer = Completer<void>();
        repository.onRefresh = () => answer.future;
        final cubit = buildCubit();
        final refreshed = cubit.refresh();

        await cubit.close();
        answer.complete();

        await expectLater(refreshed, completes);
        expect(cubit.state.isRefreshing, isTrue);
      });
    });
  });
}
