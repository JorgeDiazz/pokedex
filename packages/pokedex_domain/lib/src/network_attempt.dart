import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/src/pokedex_failure.dart';

/// What a request of the repository says about the connection.
enum NetworkOutcome {
  /// A complete response arrived, with any status: the network works.
  reached,

  /// The request failed as a [NoConnection].
  noConnection,
}

/// A request of the repository that ended, as
/// `PokemonRepository.networkAttempts` reports it.
///
/// It says when the request began because a request can end long after the
/// connection changed. A request that left while there was no network fails
/// as a [NoConnection] even if the network came back while it waited: that
/// failure is about the moment the request began, not about now. Whoever
/// shows the notice of no connection compares [startedAt] with the moment the
/// system last reported a network, and ignores the failures that began
/// before it (AC-O10).
final class NetworkAttempt extends Equatable {
  /// Creates the report of a request that ended.
  const new({required this.outcome, required this.startedAt});

  /// What the request says about the connection.
  final NetworkOutcome outcome;

  /// When the request began, by the clock the repository was given.
  ///
  /// It is compared with moments read from that same clock.
  final DateTime startedAt;

  @override
  List<Object?> get props => [outcome, startedAt];
}
