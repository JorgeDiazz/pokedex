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
class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  /// Creates the Cubit of the detail of the Pokémon [id]. It does nothing
  /// until [open].
  ///
  /// [entry] is the row of the listing that the detail was opened from,
  /// when the composition has it: its name and its sprite show from the
  /// first instant. Without it, on a direct link, they show when the detail
  /// arrives (AC-D7).
  new({required int id, required this._repository, PokedexEntry? entry})
    : super(PokemonDetailLoading(id: id, entry: entry));

  final PokemonRepository _repository;
  final _subscriptions = <StreamSubscription<void>>[];

  /// Starts listening to the saved detail and asks for it.
  ///
  /// It is called once. A detail that is saved shows with the first event
  /// of the stream, before its request ends (AC-D7, AC-O2).
  Future<void> open() async {
    _subscriptions.add(
      _repository.watchPokemon(state.id).listen((detail) {
        if (detail == null) return;
        emit(
          PokemonDetailLoaded(id: state.id, detail: detail, entry: state.entry),
        );
      }, onError: addError),
    );
    await _ensure();
  }

  /// Ensures the detail and shows why when that fails.
  ///
  /// An error that is not a [PokedexFailure] is a defect: it goes to the
  /// error report (AC-N5) and shows as an [UnexpectedResponse], so that
  /// the screen is never left waiting.
  Future<void> _ensure() async {
    try {
      await _repository.ensurePokemon(state.id);
    } on PokedexFailure catch (failure) {
      _fail(failure);
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      _fail(const UnexpectedResponse());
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
    await Future.wait([
      for (final subscription in _subscriptions) subscription.cancel(),
    ]);
    await super.close();
  }
}
