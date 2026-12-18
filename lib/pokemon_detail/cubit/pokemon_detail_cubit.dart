import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

part 'pokemon_detail_state.dart';

/// Shows the detail of one Pokémon (decision 0005).
///
/// There is one Cubit for each detail that is open. It shows the detail as
/// soon as the stream of the repository delivers it, and a failure only
/// while there is no detail to show: what is saved stays when a later
/// request fails (AC-O6).
///
/// It owns one cancellation signal, hands it to every request and cancels
/// it when it closes, so that leaving the detail abandons the request that
/// is on its way (AC-N1).
class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  /// Creates the Cubit of the detail of the Pokémon [id]. It does nothing
  /// until [open].
  ///
  /// [entry] is the row of the listing that the detail was opened from,
  /// when the composition has it: its name and its sprite show from the
  /// first instant. Without it, on a direct link, they show when the detail
  /// arrives (AC-D7).
  new({
    required int id,
    required this._repository,
    required this._connectionMonitor,
    PokedexEntry? entry,
  }) : super(PokemonDetailLoading(id: id, entry: entry));

  final PokemonRepository _repository;
  final ConnectionMonitor _connectionMonitor;
  final _cancellation = CancellationSignal();
  final _subscriptions = <StreamSubscription<void>>[];

  /// Whether a request of the detail is on its way.
  bool _isAsking = false;

  /// Whether the connection came back since the request that is on its way
  /// began.
  bool _hasReconnected = false;

  /// Starts listening to the saved detail and asks for it.
  ///
  /// It is called once. A detail that is saved shows with the first event
  /// of the stream, before its request ends (AC-D7, AC-O2).
  ///
  /// From here on the Cubit also listens to the connection, only to know
  /// when it comes back (AC-O10). Then a detail that failed for lack of
  /// connection is asked for again, as with [retry], and one that shows is
  /// ensured again, which revalidates it when it is stale. A detail that
  /// was not found, or that failed for another reason, stays as it is:
  /// neither failed for lack of connection, so the connection coming back
  /// says nothing new about them (AC-D2, AC-D3). What the system reports
  /// never keeps a request from being made (AC-N4).
  Future<void> open() async {
    _subscriptions
      ..add(
        _repository.watchPokemon(state.id).listen((detail) {
          if (detail == null) return;
          emit(
            PokemonDetailLoaded(
              id: state.id,
              detail: detail,
              entry: state.entry,
            ),
          );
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
    await _ensure();
  }

  void _onConnectionBack() {
    _hasReconnected = true;
    if (state is PokemonDetailNotFound || state is PokemonDetailFailure) return;
    unawaited(retry());
  }

  /// Asks for the detail again (AC-D2, AC-D3, AC-O3).
  ///
  /// The state goes back to loading, unless the detail already shows: then
  /// it stays, and the request only revalidates it when it is stale. It
  /// does nothing while a request is on its way, nor once the Cubit is
  /// closed.
  Future<void> retry() async {
    if (_isAsking || isClosed) return;
    if (state
        case PokemonDetailNotFound() ||
            PokemonDetailOffline() ||
            PokemonDetailFailure()) {
      emit(PokemonDetailLoading(id: state.id, entry: state.entry));
    }
    await _ensure();
  }

  /// Ensures the detail and shows why when that fails.
  ///
  /// A request that fails for lack of connection is made again when the
  /// connection came back since it began, once for every time it came
  /// back, and nothing shows for the try that failed: that request left
  /// before there was a connection (AC-O10). Nothing is asked for and
  /// nothing shows once the Cubit is closed.
  Future<void> _ensure() async {
    _isAsking = true;
    PokedexFailure? failure;
    do {
      _hasReconnected = false;
      failure = await _failureOfRequest();
      if (isClosed) return;
    } while (failure is NoConnection && _hasReconnected);
    _isAsking = false;
    if (failure != null) _fail(failure);
  }

  /// Why the request of the detail failed, or `null` when it did not.
  ///
  /// An error that is not a [PokedexFailure] is a defect: it goes to the
  /// error report (AC-N5) and shows as an [UnexpectedResponse], so that
  /// the screen is never left waiting.
  Future<PokedexFailure?> _failureOfRequest() async {
    try {
      await _repository.ensurePokemon(state.id, cancellation: _cancellation);
      return null;
    } on PokedexFailure catch (failure) {
      return failure;
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      return const UnexpectedResponse();
    }
  }

  void _fail(PokedexFailure failure) {
    if (state is PokemonDetailLoaded) return;
    final PokemonDetailState(:id, :entry) = state;
    emit(switch (failure) {
      NotFound() => PokemonDetailNotFound(id: id, entry: entry),
      NoConnection() => PokemonDetailOffline(id: id, entry: entry),
      RequestTimeout() || ServerError() || UnexpectedResponse() =>
        PokemonDetailFailure(id: id, failure: failure, entry: entry),
    });
  }

  @override
  Future<void> close() async {
    _cancellation.cancel();
    // The Cubit closes before anything is awaited, so that a request that
    // ends while the subscriptions are cancelled finds it closed.
    final closed = super.close();
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
    ]);
    await closed;
  }
}
