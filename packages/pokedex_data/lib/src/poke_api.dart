import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:pokedex_data/src/models/pokemon_page_response.dart';
import 'package:pokedex_data/src/models/pokemon_response.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Root of the read-only PokéAPI v2 that every request is resolved against.
///
/// It ends with a slash so that relative paths are appended to it instead of
/// replacing its last segment.
final Uri pokeApiBaseUrl = Uri.parse('https://pokeapi.co/api/v2/');

/// How long a request has to get its complete response (AC-N1).
const _timeLimit = Duration(seconds: 10);

/// Why a request of [PokeApiClient] ended when its caller cancelled it.
///
/// It is not a failure: the caller asked for it, and nothing was learned
/// about the connection.
final class RequestCancelled implements Exception {
  /// Creates the reason of a request that its caller cancelled.
  const new();
}

/// Makes the requests to PokéAPI and to its image server, and classifies
/// every one that fails into a [PokedexFailure] (AC-N2).
///
/// A request ends in exactly one way:
///
/// * Its response is complete and is a success: the method returns it.
/// * Its response is complete and is not a success: a [NotFound] for the
///   404 of a detail or of an image, a [ServerError] for anything else.
/// * Its response is a success that cannot be read: an [UnexpectedResponse].
/// * It ends without a complete response: a [NoConnection].
/// * 10 seconds pass before the response is complete: a [RequestTimeout]
///   (AC-N1).
/// * Its caller cancels it before the response is complete: a
///   [RequestCancelled].
class PokeApiClient {
  /// Creates a client that sends its requests through `httpClient`.
  ///
  /// `httpClient` must send every request to the network: the local database
  /// is the only cache (decision 0003). PokéAPI lets a browser keep its
  /// answers for 24 hours, so on the Web the app gives a client that
  /// bypasses the HTTP cache of the browser. With the default one, a request
  /// could be answered without leaving the device: a refresh would bring
  /// nothing new, and would report that the network was reached while there
  /// is none.
  ///
  /// `decodeJson` turns the text of a response into JSON. A detail weighs up
  /// to 500 KB, so the app passes a function that decodes it away from the
  /// thread of the interface. Without one, it is decoded right here.
  new({required this._httpClient, this._decodeJson = _decodeHere});

  final http.Client _httpClient;
  final Future<Object?> Function(String body) _decodeJson;

  static Future<Object?> _decodeHere(String body) async => jsonDecode(body);

  /// The page of the listing that has [limit] Pokémon and starts after the
  /// first [offset]: `GET /pokemon?limit={limit}&offset={offset}`.
  Future<PokemonPageResponse> fetchPage({
    required int limit,
    required int offset,
  }) => _getJson(
    pokeApiBaseUrl.resolve('pokemon?limit=$limit&offset=$offset'),
    PokemonPageResponse.fromJson,
  );

  /// The detail of the Pokémon [id]: `GET /pokemon/{id}`.
  ///
  /// Throws a [NotFound] when no Pokémon has that id.
  ///
  /// [cancellation] abandons the request. If it is already cancelled, no
  /// request is made. Either way the future completes with a
  /// [RequestCancelled].
  Future<PokemonResponse> fetchPokemon(
    int id, {
    CancellationSignal? cancellation,
  }) => _getJson(
    pokeApiBaseUrl.resolve('pokemon/$id'),
    PokemonResponse.fromJson,
    cancellation: cancellation,
    missingIsNotFound: true,
  );

  /// The bytes of the image at [url], as the server sends them.
  ///
  /// Throws a [NotFound] when the server has no image there.
  Future<Uint8List> fetchImage(Uri url) => _get(url, missingIsNotFound: true);

  /// The model that [fromJson] reads from the JSON object that a GET of
  /// [url] answers with.
  Future<T> _getJson<T>(
    Uri url,
    T Function(Map<String, dynamic> json) fromJson, {
    CancellationSignal? cancellation,
    bool missingIsNotFound = false,
  }) async {
    final body = await _get(
      url,
      cancellation: cancellation,
      missingIsNotFound: missingIsNotFound,
    );
    // Whatever stops the reading is an exception: a body that is not text
    // or not JSON, a JSON that is not an object, a field that is missing or
    // has another type.
    try {
      return switch (await _decodeJson(utf8.decode(body))) {
        final Map<String, dynamic> json => fromJson(json),
        _ => throw const FormatException('The response is not a JSON object'),
      };
    } on Exception {
      throw const UnexpectedResponse();
    }
  }

  /// The body of the successful response to a GET of [url].
  Future<Uint8List> _get(
    Uri url, {
    required bool missingIsNotFound,
    CancellationSignal? cancellation,
  }) async {
    if (cancellation?.isCancelled ?? false) throw const RequestCancelled();
    final timeIsOver = Completer<void>();
    final timer = Timer(_timeLimit, timeIsOver.complete);
    final abort = Future.any([timeIsOver.future, ?cancellation?.whenCancelled]);
    final int status;
    final Uint8List body;
    try {
      // The HTTP client aborts the request when it can. While it connects it
      // cannot, so the wait for it is abandoned here as well.
      (status, body) = await Future.any([
        _send(url, abort),
        abort.then((_) => throw http.RequestAbortedException(url)),
      ]);
    } on http.RequestAbortedException {
      throw (cancellation?.isCancelled ?? false)
          ? const RequestCancelled()
          : const RequestTimeout();
    } on Exception {
      throw const NoConnection();
    } finally {
      timer.cancel();
    }
    if (status == 404 && missingIsNotFound) throw const NotFound();
    if (status ~/ 100 != 2) throw const ServerError();
    return body;
  }

  /// The status and the whole body of the response to a GET of [url], which
  /// the HTTP client aborts when [abort] completes.
  Future<(int, Uint8List)> _send(Uri url, Future<void> abort) async {
    final response = await _httpClient.send(
      http.AbortableRequest('GET', url, abortTrigger: abort),
    );
    return (response.statusCode, await response.stream.toBytes());
  }
}
