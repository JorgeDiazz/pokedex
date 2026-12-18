import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Says whether the notice of saved data shows (AC-O1): it does while the
/// state is [ConnectionStatus.offline].
///
/// The state is the connection as the last signal tells it, and there are
/// two signals (decision 0005):
///
/// * What the system reports, through the [ConnectionMonitor].
/// * What each request says, through
///   [PokemonRepository.networkAttempts]: one that got its response means
///   there is a connection, one that failed for lack of it means there is
///   none.
///
/// The last signal wins, so a request that gets its response hides the
/// notice even when the system still reports no network (AC-N4), and the
/// notice does not stay after the connection comes back (AC-O10).
///
/// The network attempts are not replayed, so this Cubit is created before
/// any other Cubit asks the repository for anything.
class ConnectionCubit extends Cubit<ConnectionStatus> {
  /// Creates the Cubit and starts listening to both signals.
  new({
    required ConnectionMonitor connectionMonitor,
    required PokemonRepository repository,
  }) : super(ConnectionStatus.online) {
    _statuses = connectionMonitor.watchStatus().listen(
      _show,
      onError: addError,
    );
    _attempts = repository.networkAttempts.listen(
      (attempt) => _show(switch (attempt.outcome) {
        NetworkOutcome.reached => ConnectionStatus.online,
        NetworkOutcome.noConnection => ConnectionStatus.offline,
      }),
      onError: addError,
    );
  }

  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<NetworkAttempt> _attempts;

  /// Emits [status] when it is a change.
  ///
  /// A Cubit emits its first state even when it equals the initial one, and
  /// a first report of a network is not the connection coming back.
  void _show(ConnectionStatus status) {
    if (status != state) emit(status);
  }

  @override
  Future<void> close() async {
    await _statuses.cancel();
    await _attempts.cancel();
    await super.close();
  }
}
