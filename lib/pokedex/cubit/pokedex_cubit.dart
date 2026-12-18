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
/// It asks for one thing at a time: while a page is on its way or a refresh
/// runs, every other request is ignored (AC-L9). After a page fails nothing
/// is asked for again until [retry], [refresh] or the connection coming
/// back (AC-L10).
class PokedexCubit extends Cubit<PokedexState> {
  /// Creates the Cubit of the listing. It does nothing until [open].
  new({required this._repository, required this._connectionMonitor})
    : super(const PokedexState());

  final PokemonRepository _repository;
  final ConnectionMonitor _connectionMonitor;
  final _subscriptions = <StreamSubscription<void>>[];
  PokedexListing _listing = _nothingSaved;

  /// Whether the connection came back while a request was on its way. That
  /// request reads it when it ends, and ensures again the pages asked for.
  bool _hasReconnected = false;

  /// Whether a refresh was asked for while a page was on its way. It runs
  /// when that page ends.
  bool _isRefreshWaiting = false;

  bool get _isBusy => state.isLoadingPage || state.isRefreshing;

  /// Starts listening to the saved listing and asks for the first page.
  ///
  /// It is called once. The state stays loading until the first page is
  /// ensured and the stream delivered a listing with entries, or one that
  /// is known to be empty (AC-L5, AC-L7).
  ///
  /// From here on, every time the connection comes back the pages asked
  /// for are ensured again, in order: what is fresh makes no request, what
  /// is stale is revalidated and what failed is tried again (AC-O10). If a
  /// request is on its way at that moment, they are ensured again when it
  /// ends, because it may still fail for the connection it started without.
  /// What the system reports never keeps a request from being made (AC-N4).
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
    await _ask(() => _ensurePages(from: 0), pageCount: 1);
  }

  void _onConnectionBack() {
    if (_isBusy) {
      _hasReconnected = true;
    } else {
      unawaited(_ask(() => _ensurePages(from: 0)));
    }
  }

  /// Asks for the page after the last one asked for (AC-L8).
  ///
  /// A page that is already saved shows at once. It does nothing while
  /// there are no entries, while another request is on its way (AC-L9),
  /// after a page failed (AC-L10) and at the end of the list (AC-L11), so
  /// the screen can call it every time it nears its end or is not full
  /// (AC-L12).
  ///
  /// It does nothing either while the stream has not delivered every page
  /// asked for: the request of a page can end before its entries arrive,
  /// and until they do nobody knows whether another page follows (AC-L11).
  Future<void> loadNextPage() async {
    if (state.status != PokedexStatus.success ||
        state.pageFailure != null ||
        state.hasReachedEnd ||
        state.entries.length < state.pageCount * pokedexPageSize) {
      return;
    }
    final next = state.pageCount;
    await _ask(() => _ensurePages(from: next), pageCount: next + 1);
  }

  /// Asks again for the last page asked for, which is the one that failed
  /// (AC-L6, AC-L10).
  ///
  /// In the empty state it asks for the first page whatever its age, as a
  /// refresh does, so that the button of that state always makes a request
  /// (AC-L7). It does nothing before [open].
  Future<void> retry() async {
    if (state.pageCount == 0) return;
    await (state.status == PokedexStatus.empty
        ? _ask(_repository.refresh, pageCount: 1)
        : _ask(() => _ensurePages(from: state.pageCount - 1)));
  }

  /// Asks for the first page again, whatever its age, and goes back to one
  /// page asked for (AC-L14).
  ///
  /// The other saved pages go stale: each shows again, and is revalidated,
  /// when [loadNextPage] reaches it. Taking the list back to its start is
  /// up to the screen. If the refresh fails nothing changes, and
  /// [PokedexState.refreshFailure] says why.
  ///
  /// While a page is on its way the refresh waits for it: this call
  /// completes at once and the refresh runs when that page ends, as
  /// [PokedexState.isRefreshing] then says. While another refresh is on its
  /// way it does nothing.
  Future<void> refresh() async {
    if (state.isRefreshing) return;
    if (state.isLoadingPage) {
      _isRefreshWaiting = true;
      return;
    }
    _show(state.copyWith(isRefreshing: true, refreshFailure: () => null));
    final failure = await _failureOf(_repository.refresh);
    if (isClosed) return;
    _show(
      failure == null
          ? state.copyWith(
              pageCount: 1,
              isRefreshing: false,
              pageFailure: () => null,
            )
          : state.copyWith(isRefreshing: false, refreshFailure: () => failure),
    );
    if (_hasReconnected) {
      _hasReconnected = false;
      await _ask(() => _ensurePages(from: 0));
    }
  }

  /// Runs [request], which asks for pages, and shows how it ended, after
  /// taking the pages asked for to [pageCount] when it is given.
  ///
  /// Every request of a page goes through here, and it does nothing while
  /// another request is on its way: the repository does not join two
  /// requests for the same page (AC-L9).
  ///
  /// If the connection came back meanwhile, the pages asked for are ensured
  /// again from the first one before the state says how it ended, so that
  /// a failure that the connection already solved never shows (AC-O10). A
  /// refresh that waited goes first: it runs as soon as the state says how
  /// the request ended, and ensures the pages again itself when it ends.
  Future<void> _ask(Future<void> Function() request, {int? pageCount}) async {
    if (_isBusy) return;
    _show(
      state.copyWith(
        pageCount: pageCount,
        isLoadingPage: true,
        pageFailure: () => null,
      ),
    );
    var failure = await _failureOf(request);
    while (_hasReconnected && !_isRefreshWaiting && !isClosed) {
      _hasReconnected = false;
      failure = await _failureOf(() => _ensurePages(from: 0));
    }
    if (isClosed) return;
    _show(state.copyWith(isLoadingPage: false, pageFailure: () => failure));
    if (_isRefreshWaiting) {
      _isRefreshWaiting = false;
      await refresh();
    }
  }

  /// Ensures the pages asked for, in order, from the page [from] on.
  Future<void> _ensurePages({required int from}) async {
    for (var page = from; page < state.pageCount; page++) {
      await _repository.ensurePage(page);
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
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
    ]);
    await super.close();
  }
}
