import 'package:equatable/equatable.dart';

/// Why a request of the repository failed, in one of five cases (AC-N2).
///
/// The data layer classifies every failed request into exactly one case and
/// throws it. It is the only kind of error that crosses the contracts of the
/// domain on purpose: anything else is a bug and goes to the error reporter.
///
/// A failure carries no text. The app resolves the message of each case from
/// its type, with a `switch` that the compiler checks for the five cases.
///
/// Two failures of the same case are equal.
sealed class PokedexFailure extends Equatable implements Exception {
  const new();

  @override
  List<Object?> get props => const [];
}

/// The request ended without a complete response before its time limit.
///
/// It covers a device without network, a failed name lookup, a refused
/// connection and a response that was cut short. It is the same on every
/// platform, because on Web the browser does not say why a request without
/// a response failed.
final class NoConnection extends PokedexFailure {
  /// Creates the failure of a request that got no complete response.
  const new();
}

/// The time limit of a request, which is 10 seconds, passed before its
/// response was complete (AC-N1).
final class RequestTimeout extends PokedexFailure {
  /// Creates the failure of a request that ran out of time.
  const new();
}

/// The server answered that a detail or an image does not exist: status 404.
///
/// Only `PokemonRepository.ensurePokemon` and `PokemonRepository.loadImage`
/// throw it. A 404 to any other request is a [ServerError].
final class NotFound extends PokedexFailure {
  /// Creates the failure of a request for something that does not exist.
  const new();
}

/// The server answered with a status that is not a success, other than the
/// 404 that is a [NotFound].
final class ServerError extends PokedexFailure {
  /// Creates the failure of a request that the server did not fulfil.
  const new();
}

/// The server answered with a success, but not with the content expected.
///
/// It covers a body that is not valid JSON, a field that is missing or has
/// another type, a resource URL without an id, a detail without types, a
/// type name that `PokemonType` does not have and a detail that is about
/// another Pokémon than the one that was asked for.
final class UnexpectedResponse extends PokedexFailure {
  /// Creates the failure of a response that could not be understood.
  const new();
}
