import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

part 'pokedex_state.dart';

/// What the stream of the listing delivers while nothing is saved.
const _nothingSaved = PokedexListing(
  entries: [],
  hasNextPage: true,
  totalCount: null,
  openedCount: 0,
);

/// Shows the listing page by page (decision 0005).
///
/// It keeps one count, how many pages this session asked for, and reads
/// everything else from the last listing that the stream of the repository
/// delivered, with the rules of [PokedexListing]: what those pages show,
/// whether they reach the end and whether there is nothing to list.
///
/// Everything it asks the repository for is an operation, and operations
/// run one at a time: [open], [loadNextPage], [retry], [refresh] and
/// ensuring the pages again when the connection comes back.
///
/// * While one runs, [loadNextPage] and [retry] are ignored (AC-L9) and a
///   [refresh] waits and runs next (AC-L14). The one exception is a next
///   page asked for while the pages are ensured again: that pass ends with
///   nothing new to show, so the page is asked for when it ends (AC-L12).
/// * One that fails for lack of connection after the connection came back
///   while it ran is run again, the same one and without showing that
///   failure: its request left before there was a connection. It is run
///   again once for every time the connection came back (AC-O10).
/// * When one ends after the connection came back while it ran, and when
///   the connection comes back while none runs, the pages of this session
///   are ensured again from the first (AC-O10).
/// * After a page fails nothing is asked for again until [retry],
///   [refresh] or the connection coming back (AC-L10).
/// * Nothing runs and nothing is emitted once the Cubit is closed.
class PokedexCubit extends Cubit<PokedexState> {
  /// Creates the Cubit of the listing. It does nothing until [open].
  new({required this._repository, required this._connectionMonitor})
    : super(const PokedexState());

  final PokemonRepository _repository;
  final ConnectionMonitor _connectionMonitor;
  final _subscriptions = <StreamSubscription<void>>[];
  PokedexListing _listing = _nothingSaved;

  /// Whether an operation is running.
  bool _isRunning = false;

  /// Whether a refresh waits for the operation that is running. The state
  /// already says that it refreshes.
  bool _isRefreshWaiting = false;

  /// Whether the connection came back since the request that is on its way
  /// began.
  bool _hasReconnected = false;

  /// Whether the pages are to be ensured again when nothing else is left
  /// to run, because the connection came back.
  bool _isEnsureAgainDue = false;

  /// Whether the next page was asked for while the pages were ensured
  /// again with nothing to show.
  bool _isNextPageWaiting = false;

  /// Starts listening to the saved listing and asks for the first page.
  ///
  /// It is called once. The state stays loading until the first page is
  /// ensured and the stream delivered a listing with entries, or one that
  /// is known to be empty (AC-L5, AC-L7).
  ///
  /// From here on the Cubit also listens to the connection, only to know
  /// when it comes back. What the system reports never keeps a request from
  /// being made (AC-N4).
  Future<void> open() async {
    _subscriptions
      ..add(
        _repository.watchPokedex().listen((listing) {
          _listing = listing;
          _show(state);
        }, onError: addError),
      )
      ..add(
        // The first report is the current status, and no report repeats the
        // one before: a later `online` is the connection coming back.
        _connectionMonitor
            .watchStatus()
            .skip(1)
            .where((status) => status == ConnectionStatus.online)
            .listen((_) => _onConnectionBack(), onError: addError),
      );
    await _load(() => _repository.ensurePage(0), pageCount: 1);
  }

  /// Asks for the page after the last one asked for (AC-L8).
  ///
  /// A page that is already saved shows at once. It does nothing while
  /// there are no entries, while an operation runs (AC-L9), after a page
  /// failed (AC-L10) and at the end of the list (AC-L11), so the screen can
  /// call it every time it nears its end or is not full (AC-L12).
  ///
  /// It does nothing either while the stream has not delivered every page
  /// asked for: the request of a page can end before its entries arrive,
  /// and until they do nobody knows whether another page follows (AC-L11).
  ///
  /// While the pages are ensured again after the connection came back, the
  /// call is kept and made when that ends: the screen gets no state to ask
  /// again with (AC-L12).
  Future<void> loadNextPage() async {
    if (_isRunning) {
      // Any other operation shows that it runs, and how it ends.
      _isNextPageWaiting = !state.isLoadingPage && !state.isRefreshing;
      return;
    }
    if (state.status != PokedexStatus.success ||
        state.pageFailure != null ||
        state.hasReachedEnd ||
        state.entries.length < state.pageCount * pokedexPageSize) {
      return;
    }
    final next = state.pageCount;
    await _load(() => _repository.ensurePage(next), pageCount: next + 1);
  }

  /// Asks again for the last page asked for, which is the one that failed
  /// (AC-L6, AC-L10).
  ///
  /// In the empty state it asks for the first page whatever its age, as a
  /// refresh does, so that the button of that state always makes a request
  /// (AC-L7). It does nothing while an operation runs, nor before [open].
  Future<void> retry() async {
    if (_isRunning || state.pageCount == 0) return;
    await (state.status == PokedexStatus.empty
        ? _load(_repository.refresh, pageCount: 1)
        : _load(() => _repository.ensurePage(state.pageCount - 1)));
  }

  /// Asks for the first page again, whatever its age, and goes back to one
  /// page asked for (AC-L14).
  ///
  /// The other saved pages go stale: each shows again, and is revalidated,
  /// when [loadNextPage] reaches it. Taking the list back to its start is
  /// up to the screen. If the refresh fails nothing changes, and
  /// [PokedexState.refreshFailure] says why.
  ///
  /// While another operation runs the refresh waits for it and runs next:
  /// this call completes at once, and [PokedexState.isRefreshing] is true
  /// from this moment until the refresh ends, so that the screen shows it
  /// all along. While a refresh runs or waits, another one does nothing.
  Future<void> refresh() async {
    if (state.isRefreshing || isClosed) return;
    if (_isRunning) {
      _isRefreshWaiting = true;
      _show(state.copyWith(isRefreshing: true, refreshFailure: () => null));
      return;
    }
    await _refresh();
  }

  Future<void> _refresh() => _run(
    _repository.refresh,
    begin: state.copyWith(isRefreshing: true, refreshFailure: () => null),
    end: (failure) => failure == null
        ? state.copyWith(
            pageCount: 1,
            isRefreshing: false,
            pageFailure: () => null,
          )
        : state.copyWith(isRefreshing: false, refreshFailure: () => failure),
  );

  /// Runs [request], which asks for a page, showing the last page asked
  /// for as on its way meanwhile, after taking the pages asked for to
  /// [pageCount] when it is given.
  Future<void> _load(Future<void> Function() request, {int? pageCount}) => _run(
    request,
    begin: state.copyWith(
      pageCount: pageCount,
      isLoadingPage: true,
      pageFailure: () => null,
    ),
    end: (failure) =>
        state.copyWith(isLoadingPage: false, pageFailure: () => failure),
  );

  void _onConnectionBack() {
    // The failure of a refresh that shows is from before the connection
    // came back. It goes, and the refresh is not repeated: the list never
    // goes back to one page unasked.
    if (state.refreshFailure != null) {
      _show(state.copyWith(refreshFailure: () => null));
    }
    _hasReconnected = true;
    _isEnsureAgainDue = true;
    if (!_isRunning) unawaited(_runNext());
  }

  /// Ensures again the pages of this session, from the first, because the
  /// connection came back (AC-O10): what is fresh makes no request, what is
  /// stale is revalidated.
  ///
  /// A page that failed for lack of connection is asked for again, and
  /// shows as on its way. One that failed for another reason stays failed
  /// until [retry]: only the pages before it are ensured.
  Future<void> _ensureAgain() {
    final showing = state.pageFailure;
    if (showing is NoConnection) {
      return _load(() => _ensurePages(state.pageCount));
    }
    final saved = showing == null ? state.pageCount : state.pageCount - 1;
    return _run(
      () => _ensurePages(saved),
      begin: state,
      end: (failure) =>
          failure == null ? state : state.copyWith(pageFailure: () => failure),
    );
  }

  /// Ensures the first [count] pages, in order, until the Cubit is closed.
  Future<void> _ensurePages(int count) async {
    for (var page = 0; page < count && !isClosed; page++) {
      await _repository.ensurePage(page);
    }
  }

  /// Runs one operation: shows [begin], makes [request] and shows what
  /// [end] gives for how it ended. Then it runs what waited for it.
  ///
  /// Every request goes through here, one at a time: the callers do not
  /// start an operation while another runs (AC-L9).
  ///
  /// A request that fails for lack of connection is made again when the
  /// connection came back since it began, and nothing shows for the try
  /// that failed.
  Future<void> _run(
    Future<void> Function() request, {
    required PokedexState begin,
    required PokedexState Function(PokedexFailure? failure) end,
  }) async {
    if (isClosed) return;
    _isRunning = true;
    _show(begin);
    PokedexFailure? failure;
    do {
      _hasReconnected = false;
      failure = await _failureOf(request);
      if (isClosed) return;
    } while (failure is NoConnection && _hasReconnected);
    _show(end(failure));
    _isRunning = false;
    // A request that fails for lack of connection began after the last
    // time the connection came back: there is no connection to ensure
    // anything again with.
    if (failure is NoConnection) _isEnsureAgainDue = false;
    await _runNext();
  }

  /// Runs what waits for the operation that ended: a refresh that was asked
  /// for meanwhile, after it the pages again when the connection came back,
  /// and last the next page that was asked for while they were ensured.
  Future<void> _runNext() async {
    if (_isRefreshWaiting) {
      _isRefreshWaiting = false;
      // A refresh goes back to one page: a next page asked for before it
      // is no longer what the screen wants.
      _isNextPageWaiting = false;
      await _refresh();
    } else if (_isEnsureAgainDue) {
      _isEnsureAgainDue = false;
      await _ensureAgain();
    } else if (_isNextPageWaiting) {
      _isNextPageWaiting = false;
      await loadNextPage();
    }
  }

  /// Why [request] failed, or `null` when it did not.
  ///
  /// An error that is not a [PokedexFailure] is a defect: it goes to the
  /// error report (AC-N5) and shows as an [UnexpectedResponse], so that
  /// the screen is never left waiting.
  Future<PokedexFailure?> _failureOf(Future<void> Function() request) async {
    try {
      await request();
      return null;
    } on PokedexFailure catch (failure) {
      return failure;
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      return const UnexpectedResponse();
    }
  }

  /// Emits [next] with what the last listing gives the pages it asked for.
  void _show(PokedexState next) {
    final entries = _listing.firstPages(next.pageCount);
    emit(
      next.copyWith(
        status: _statusOf(next, hasEntries: entries.isNotEmpty),
        entries: entries,
        hasReachedEnd: _listing.endsWithin(next.pageCount),
        totalCount: () => _listing.totalCount,
        openedCount: _listing.openedCount,
      ),
    );
  }

  /// The status of [next], which still holds the status before it.
  ///
  /// The first page leaves the loading status only when its request ended,
  /// also when the stream delivers its entries before that. Once there are
  /// entries, a request on its way does not hide them.
  PokedexStatus _statusOf(PokedexState next, {required bool hasEntries}) {
    final isFirstLoad = !hasEntries || next.status == PokedexStatus.loading;
    if (next.isLoadingPage && isFirstLoad) return PokedexStatus.loading;
    if (hasEntries) return PokedexStatus.success;
    return switch (next.pageFailure) {
      NoConnection() => PokedexStatus.empty,
      PokedexFailure() => PokedexStatus.failure,
      null when _listing.isKnownEmpty => PokedexStatus.empty,
      null => PokedexStatus.loading,
    };
  }

  @override
  Future<void> close() async {
    // The Cubit closes before anything is awaited, so that a request that
    // ends while the subscriptions are cancelled finds it closed.
    final closed = super.close();
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
    ]);
    await closed;
  }
}
