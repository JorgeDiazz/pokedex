import 'dart:async';
import 'dart:typed_data';

import 'package:pokedex_data/src/database.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/poke_api.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// How long what is saved stays fresh (AC-O5).
const _freshFor = Duration(hours: 24);

/// How much the saved images may weigh in all (AC-O12).
const int _imageByteLimit = 50 * 1024 * 1024;

/// The [PokemonRepository] that serves PokéAPI from the local database.
///
/// Reading and synchronizing never mix (decision 0003). What the screens
/// show comes from the streams of the [PokedexDatabase]. A request of the
/// [PokeApiClient] is written to the database first, and reaches a screen
/// from there (G-D7).
class CachedPokemonRepository implements PokemonRepository {
  /// Creates a repository over `api` and `database`.
  ///
  /// `now` is the clock that dates what is saved and decides what is stale.
  /// The tests give it one that they move.
  new({required this._api, required this._database, this._now = DateTime.now});

  final PokeApiClient _api;
  final PokedexDatabase _database;
  final DateTime Function() _now;
  final _attempts = StreamController<NetworkAttempt>.broadcast();

  @override
  Stream<NetworkAttempt> get networkAttempts => _attempts.stream;

  @override
  Stream<PokedexListing> watchPokedex() =>
      _withoutErrors(_database.watchListing());

  @override
  Stream<PokemonDetail?> watchPokemon(int id) =>
      _withoutErrors(_database.watchDetail(id));

  @override
  Future<void> ensurePage(int page) =>
      _ensure(_database.pageSavedAt(page), () => _syncPage(page));

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) =>
      _ensure(
        _database.detailSavedAt(id),
        () => _syncPokemon(id, cancellation),
      );

  @override
  Future<void> refresh() => _syncPage(0, isRefresh: true);

  @override
  Future<Uint8List> loadImage(Uri url) async {
    final saved = await _database.useImage(url, at: _now());
    if (saved != null) return saved;
    final missingSince = await _database.imageMissingSince(url);
    if (missingSince != null && !_isStale(missingSince)) throw const NotFound();
    return await _reporting(() async {
      try {
        final bytes = await _api.fetchImage(url);
        await _database.saveImage(
          url,
          bytes,
          at: _now(),
          byteLimit: _imageByteLimit,
        );
        return bytes;
      } on NotFound {
        await _database.saveMissingImage(url, at: _now());
        rethrow;
      }
    });
  }

  /// The policy of an `ensure`, by when what it asks for was saved.
  ///
  /// Absent, it waits for [sync] and throws its failure. Stale, it leaves
  /// [sync] running: if that fails what is saved stays, and only
  /// [networkAttempts] shows it. Fresh, it does nothing.
  Future<void> _ensure(
    Future<DateTime?> whenSaved,
    Future<void> Function() sync,
  ) async {
    final savedAt = await whenSaved;
    if (savedAt == null) {
      await sync();
    } else if (_isStale(savedAt)) {
      unawaited(sync().onError<PokedexFailure>((_, _) {}));
    }
  }

  bool _isStale(DateTime savedAt) => _now().difference(savedAt) >= _freshFor;

  /// Asks for the page number [page] and replaces what was saved of it.
  Future<void> _syncPage(int page, {bool isRefresh = false}) =>
      _reporting(() async {
        final response = await _api.fetchPage(
          limit: pokedexPageSize,
          offset: page * pokedexPageSize,
        );
        await _database.savePage(
          page: page,
          entries: response.toEntries(),
          hasNextPage: response.next != null,
          totalCount: response.count,
          savedAt: _now(),
          markOtherPagesStale: isRefresh,
        );
      });

  /// Asks for the detail of the Pokémon [id] and replaces the saved one.
  Future<void> _syncPokemon(int id, CancellationSignal? cancellation) async {
    try {
      await _reporting(() async {
        final response = await _api.fetchPokemon(
          id,
          cancellation: cancellation,
        );
        // Saved under another id, it would never reach who watches this one.
        if (response.id != id) throw const UnexpectedResponse();
        await _database.saveDetail(response.toDetail(), savedAt: _now());
      });
    } on RequestCancelled {
      // The caller knows that it cancelled: nothing was written, nothing is
      // reported and nothing failed (AC-N1).
    }
  }

  /// Runs a request with the writing of its answer, and then tells
  /// [networkAttempts] what the request said about the connection and when
  /// it began.
  ///
  /// A request that ran out of time or that was cancelled says nothing.
  Future<T> _reporting<T>(Future<T> Function() requestAndWrite) async {
    // The request can end long after the connection changed: what it says
    // is about this moment (AC-O10).
    final startedAt = _now();
    void report(NetworkOutcome outcome) =>
        _attempts.add(NetworkAttempt(outcome: outcome, startedAt: startedAt));
    try {
      final answer = await requestAndWrite();
      report(NetworkOutcome.reached);
      return answer;
    } on PokedexFailure catch (failure) {
      switch (failure) {
        case NoConnection():
          report(NetworkOutcome.noConnection);
        case NotFound() || ServerError() || UnexpectedResponse():
          report(NetworkOutcome.reached);
        case RequestTimeout():
        // Running out of time says nothing about the connection.
      }
      rethrow;
    }
  }

  /// [saved] without its errors, which go to the zone of whoever asked for
  /// the stream.
  ///
  /// An error of the database is a bug, not an event that a listener
  /// handles: the app reports what reaches its zone (AC-N5).
  static Stream<T> _withoutErrors<T>(Stream<T> saved) =>
      saved.handleError(Zone.current.handleUncaughtError);
}
