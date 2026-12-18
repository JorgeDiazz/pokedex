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

  /// Whether the connection came back while a request was on its way. That
  /// request reads it when it ends, and ensures the detail again.
  bool _hasReconnected = false;

  /// Starts listening to the saved detail and asks for it.
  ///
  /// It is called once. A detail that is saved shows with the first event
  /// of the stream, before its request ends (AC-D7, AC-O2).
  ///
  /// From here on, every time the connection comes back the detail is
  /// ensured again, as with [retry] (AC-O10). If a request is on its way at
  /// that moment, the detail is ensured again when it ends, because it may
  /// still fail for the connection it started without. In the not-found
  /// state nothing is asked for: a response already said that the Pokémon
  /// does not exist (AC-D3). What the system reports never keeps a request
  /// from being made (AC-N4).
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
    if (state is PokemonDetailNotFound) return;
    if (_isAsking) {
      _hasReconnected = true;
    } else {
      unawaited(retry());
    }
  }

  /// Asks for the detail again (AC-D2, AC-D3, AC-O3).
  ///
  /// The state goes back to loading, unless the detail already shows: then
  /// it stays, and the request only revalidates it when it is stale. It
  /// does nothing while a request is on its way.
  Future<void> retry() async {
    if (_isAsking) return;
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
  /// If the connection came back meanwhile, the detail is ensured again
  /// before the state says how it ended, so that a failure that the
  /// connection already solved never shows (AC-O10). A response that found
  /// no Pokémon is final: it is not asked for again (AC-D3).
  Future<void> _ensure() async {
    _isAsking = true;
    PokedexFailure? failure;
    do {
      _hasReconnected = false;
      failure = await _failureOfRequest();
    } while (_hasReconnected && failure is! NotFound && !isClosed);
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
    if (isClosed || state is PokemonDetailLoaded) return;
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
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
    ]);
    await super.close();
  }
}
