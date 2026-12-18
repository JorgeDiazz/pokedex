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
/// notice even when the system still reports no network (AC-N4).
///
/// One signal does not count: the failure of a request that began before
/// the network came back. That request left without a connection, and its
/// failure says nothing about the connection of now, however late it
/// arrives. So the notice does not come back after the connection does, for
/// a page, a refresh, a detail, an image or a revalidation in the
/// background alike (AC-O10).
///
/// The network attempts are not replayed, so this Cubit is created before
/// any other Cubit asks the repository for anything.
class ConnectionCubit extends Cubit<ConnectionStatus> {
  /// Creates the Cubit and starts listening to both signals.
  ///
  /// `now` is the clock that the repository reads when a request begins:
  /// the moments of both are compared with each other.
  new({
    required ConnectionMonitor connectionMonitor,
    required PokemonRepository repository,
    required this._now,
  }) : super(ConnectionStatus.online) {
    _statuses = connectionMonitor.watchStatus().listen(
      _onStatus,
      onError: addError,
    );
    _attempts = repository.networkAttempts.listen(
      _onAttempt,
      onError: addError,
    );
  }

  final DateTime Function() _now;
  late final StreamSubscription<ConnectionStatus> _statuses;
  late final StreamSubscription<NetworkAttempt> _attempts;

  /// What the system reported last, or `null` before its first report.
  ConnectionStatus? _reported;

  /// When the network came back for the last time, or `null` if it never
  /// did.
  DateTime? _cameBackAt;

  void _onStatus(ConnectionStatus status) {
    // The first report is the status of now: only a network that follows no
    // network is the network coming back.
    if (status == ConnectionStatus.online &&
        _reported == ConnectionStatus.offline) {
      _cameBackAt = _now();
    }
    _reported = status;
    _show(status);
  }

  void _onAttempt(NetworkAttempt attempt) {
    final cameBackAt = _cameBackAt;
    switch (attempt.outcome) {
      case NetworkOutcome.reached:
        _show(ConnectionStatus.online);
      case NetworkOutcome.noConnection:
        final beganEarlier =
            cameBackAt != null && attempt.startedAt.isBefore(cameBackAt);
        if (!beganEarlier) _show(ConnectionStatus.offline);
    }
  }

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
