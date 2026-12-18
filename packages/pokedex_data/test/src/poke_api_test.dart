import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

final Uri _imageUrl = Uri.parse('https://example.com/images/1.png');

/// The requests of the client that answer with JSON, by what each asks for.
final _jsonRequests = <String, Future<Object?> Function(PokeApiClient client)>{
  'a page': (client) => client.fetchPage(limit: 20, offset: 0),
  'a detail': (client) => client.fetchPokemon(1),
};

/// Every request of the client, by what each one asks for.
final _requests = <String, Future<Object?> Function(PokeApiClient client)>{
  ..._jsonRequests,
  'an image': (client) => client.fetchImage(_imageUrl),
};

/// A server that answers every request with [status] and [body].
MockClient _answering(String body, {int status = 200}) =>
    MockClient((_) async => http.Response.bytes(utf8.encode(body), status));

/// A server that never answers: a request ends only when it is aborted.
MockClient _silent({void Function()? onAbort}) =>
    MockClient.streaming((request, _) async {
      await (request as http.Abortable).abortTrigger;
      onAbort?.call();
      throw http.RequestAbortedException(request.url);
    });

/// A client that cannot abort: a request to it never ends.
MockClient _deaf() =>
    MockClient.streaming((_, _) => Completer<http.StreamedResponse>().future);

/// What [future] completed with, its value or its error, once it did.
List<Object?> _settled(Future<Object?> future) {
  final settled = <Object?>[];
  unawaited(future.then(settled.add, onError: settled.add));
  return settled;
}

void main() {
  group('pokeApiBaseUrl', () {
    test('A-1 resolves the paginated list endpoint of PokéAPI v2', () {
      final firstPage = pokeApiBaseUrl.resolve('pokemon?limit=20&offset=0');

      expect(
        firstPage.toString(),
        equals('https://pokeapi.co/api/v2/pokemon?limit=20&offset=0'),
      );
    });
  });

  group(PokeApiClient, () {
    group('fetchPage', () {
      test('AC-L1 asks for the first page of 20 with a single GET to '
          '/pokemon?limit=20&offset=0', () async {
        final requests = <http.Request>[];
        final client = PokeApiClient(
          httpClient: MockClient((request) async {
            requests.add(request);
            return http.Response(_fixture('page_0.json'), 200);
          }),
        );

        final page = await client.fetchPage(limit: 20, offset: 0);

        expect(requests, hasLength(1));
        expect(requests.single.method, equals('GET'));
        expect(
          requests.single.url,
          equals(
            Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=20&offset=0'),
          ),
        );
        expect(page.count, equals(1351));
        expect(page.results, hasLength(20));
      });

      test('AC-N2 makes a 404 to a page a $ServerError', () {
        final client = PokeApiClient(httpClient: _answering('', status: 404));

        expect(
          client.fetchPage(limit: 20, offset: 0),
          throwsA(const ServerError()),
        );
      });
    });

    group('fetchPokemon', () {
      test('asks for a detail with a single GET to /pokemon/{id}', () async {
        final requests = <http.Request>[];
        final client = PokeApiClient(
          httpClient: MockClient((request) async {
            requests.add(request);
            return http.Response(_fixture('pokemon_1.json'), 200);
          }),
        );

        final pokemon = await client.fetchPokemon(1);

        expect(requests, hasLength(1));
        expect(requests.single.method, equals('GET'));
        expect(
          requests.single.url,
          equals(Uri.parse('https://pokeapi.co/api/v2/pokemon/1')),
        );
        expect(pokemon.name, equals('bulbasaur'));
      });

      test('AC-N2 makes a 404 to a detail a $NotFound', () {
        final client = PokeApiClient(
          httpClient: _answering('Not Found', status: 404),
        );

        expect(client.fetchPokemon(99999), throwsA(const NotFound()));
      });

      test(
        'AC-N1 makes no request when the signal is already cancelled',
        () async {
          var requests = 0;
          final client = PokeApiClient(
            httpClient: MockClient((_) async {
              requests++;
              return http.Response(_fixture('pokemon_1.json'), 200);
            }),
          );
          final cancellation = CancellationSignal()..cancel();

          await expectLater(
            client.fetchPokemon(1, cancellation: cancellation),
            throwsA(isA<RequestCancelled>()),
          );
          expect(requests, equals(0));
        },
      );

      test('AC-N1 aborts the request in flight as soon as the signal is '
          'cancelled, without waiting for the time limit', () {
        fakeAsync((async) {
          var aborted = false;
          final client = PokeApiClient(
            httpClient: _silent(onAbort: () => aborted = true),
          );
          final cancellation = CancellationSignal();
          final settled = _settled(
            client.fetchPokemon(1, cancellation: cancellation),
          );
          async.flushMicrotasks();
          final settledInFlight = [...settled];

          cancellation.cancel();
          async.flushMicrotasks();

          expect(settledInFlight, isEmpty);
          expect(settled.single, isA<RequestCancelled>());
          expect(aborted, isTrue);
          expect(async.elapsed, equals(Duration.zero));
        });
      });

      test('AC-N1 abandons as soon as the signal is cancelled a request '
          'that the HTTP client cannot abort', () {
        fakeAsync((async) {
          final client = PokeApiClient(httpClient: _deaf());
          final cancellation = CancellationSignal();
          final settled = _settled(
            client.fetchPokemon(1, cancellation: cancellation),
          );
          async.flushMicrotasks();
          final settledInFlight = [...settled];

          cancellation.cancel();
          async.flushMicrotasks();

          expect(settledInFlight, isEmpty);
          expect(settled.single, isA<RequestCancelled>());
          expect(async.elapsed, equals(Duration.zero));
        });
      });

      test('AC-N1 returns a detail whose response is complete when the '
          'signal is cancelled right after its last byte arrives', () async {
        final cancellation = CancellationSignal();
        final client = PokeApiClient(
          httpClient: MockClient.streaming((_, _) async {
            late final StreamController<List<int>> body;
            body = StreamController(
              sync: true,
              // Once the client listens, it gets the whole body in one go.
              onListen: () => scheduleMicrotask(() {
                body.add(utf8.encode(_fixture('pokemon_1.json')));
                unawaited(body.close());
                cancellation.cancel();
              }),
            );
            return http.StreamedResponse(body.stream, 200);
          }),
        );

        final pokemon = await client.fetchPokemon(
          1,
          cancellation: cancellation,
        );

        expect(cancellation.isCancelled, isTrue);
        expect(pokemon.name, equals('bulbasaur'));
      });

      test('AC-N1 returns a detail whose response is complete when the '
          'signal is cancelled while its JSON is decoded', () async {
        final cancellation = CancellationSignal();
        final client = PokeApiClient(
          httpClient: _answering(_fixture('pokemon_1.json')),
          decodeJson: (body) async {
            cancellation.cancel();
            return jsonDecode(body);
          },
        );

        final pokemon = await client.fetchPokemon(
          1,
          cancellation: cancellation,
        );

        expect(cancellation.isCancelled, isTrue);
        expect(pokemon.name, equals('bulbasaur'));
      });

      test('AC-N1 tells a caller that cancelled after the time limit that '
          'it cancelled', () {
        fakeAsync((async) {
          final cancellation = CancellationSignal();
          final client = PokeApiClient(
            httpClient: MockClient.streaming((request, _) async {
              await (request as http.Abortable).abortTrigger;
              cancellation.cancel();
              throw http.RequestAbortedException(request.url);
            }),
          );

          final settled = _settled(
            client.fetchPokemon(1, cancellation: cancellation),
          );
          async.elapse(const Duration(seconds: 10));

          expect(settled.single, isA<RequestCancelled>());
        });
      });
    });

    group('fetchImage', () {
      test('returns the bytes of the image as the server sends them', () async {
        final requests = <http.Request>[];
        final client = PokeApiClient(
          httpClient: MockClient((request) async {
            requests.add(request);
            return http.Response.bytes([137, 80, 78, 71], 200);
          }),
        );

        final bytes = await client.fetchImage(_imageUrl);

        expect(bytes, equals([137, 80, 78, 71]));
        expect(requests.single.method, equals('GET'));
        expect(requests.single.url, equals(_imageUrl));
      });

      test('AC-N2 makes a 404 to an image a $NotFound', () {
        final client = PokeApiClient(httpClient: _answering('', status: 404));

        expect(client.fetchImage(_imageUrl), throwsA(const NotFound()));
      });
    });

    for (final MapEntry(key: what, value: request) in _requests.entries) {
      group('the request of $what', () {
        test('AC-N1 has 10 seconds to get its response, after which it is a '
            '$RequestTimeout', () {
          fakeAsync((async) {
            final client = PokeApiClient(httpClient: _silent());

            final settled = _settled(request(client));
            async.elapse(const Duration(milliseconds: 9999));
            expect(settled, isEmpty);
            async.elapse(const Duration(milliseconds: 1));

            expect(settled, equals([const RequestTimeout()]));
          });
        });

        test('AC-N1 is aborted when its 10 seconds pass', () {
          fakeAsync((async) {
            Duration? abortedAt;
            final client = PokeApiClient(
              httpClient: _silent(onAbort: () => abortedAt = async.elapsed),
            );

            _settled(request(client));
            async.elapse(const Duration(seconds: 11));

            expect(abortedAt, equals(const Duration(seconds: 10)));
          });
        });

        test('AC-N1 is a $RequestTimeout after 10 seconds also when the HTTP '
            'client cannot abort it', () {
          fakeAsync((async) {
            final client = PokeApiClient(httpClient: _deaf());

            final settled = _settled(request(client));
            async.elapse(const Duration(seconds: 10));

            expect(settled, equals([const RequestTimeout()]));
          });
        });

        test('AC-N1 counts the time of the body: a response whose body is '
            'not complete in 10 seconds is a $RequestTimeout', () {
          fakeAsync((async) {
            final client = PokeApiClient(
              httpClient: MockClient.streaming((request, _) async {
                final body = StreamController<List<int>>()..add([123]);
                unawaited(
                  (request as http.Abortable).abortTrigger?.then((_) {
                    body.addError(http.RequestAbortedException(request.url));
                    return body.close();
                  }),
                );
                return http.StreamedResponse(body.stream, 200);
              }),
            );

            final settled = _settled(request(client));
            async.elapse(const Duration(milliseconds: 9999));
            expect(settled, isEmpty);
            async.elapse(const Duration(milliseconds: 1));

            expect(settled, equals([const RequestTimeout()]));
          });
        });

        test('AC-N1 stops counting once the response is complete', () {
          fakeAsync((async) {
            final client = PokeApiClient(
              httpClient: _answering('', status: 500),
            );

            final settled = _settled(request(client));
            async.flushMicrotasks();

            expect(settled, equals([const ServerError()]));
            expect(async.pendingTimers, isEmpty);
          });
        });

        test('AC-N2 is a $NoConnection when it ends without a response', () {
          final client = PokeApiClient(
            httpClient: MockClient(
              (request) =>
                  throw http.ClientException('Failed host lookup', request.url),
            ),
          );

          expect(request(client), throwsA(const NoConnection()));
        });

        test('AC-N2 is a $NoConnection when the client fails in any other '
            'way before the response', () {
          final client = PokeApiClient(
            httpClient: MockClient((_) => throw Exception('handshake')),
          );

          expect(request(client), throwsA(const NoConnection()));
        });

        test('AC-N2 is a $NoConnection when its response is cut short', () {
          final client = PokeApiClient(
            httpClient: MockClient.streaming((request, _) async {
              final body = StreamController<List<int>>()
                ..add([123])
                ..addError(http.ClientException('Connection closed'));
              unawaited(body.close());
              return http.StreamedResponse(body.stream, 200);
            }),
          );

          expect(request(client), throwsA(const NoConnection()));
        });

        for (final status in [199, 300, 304, 500]) {
          test('AC-N2 is a $ServerError when its status is $status, which is '
              'not a success', () {
            final client = PokeApiClient(
              httpClient: _answering('', status: status),
            );

            expect(request(client), throwsA(const ServerError()));
          });
        }
      });
    }

    for (final MapEntry(key: what, value: request) in _jsonRequests.entries) {
      group('the response to $what', () {
        test('AC-N2 is an $UnexpectedResponse when its body is not valid '
            'JSON', () {
          final client = PokeApiClient(httpClient: _answering('<html>'));

          expect(request(client), throwsA(const UnexpectedResponse()));
        });

        test('AC-N2 is an $UnexpectedResponse when its body is not text', () {
          final client = PokeApiClient(
            httpClient: MockClient(
              (_) async => http.Response.bytes([0xff, 0xfe], 200),
            ),
          );

          expect(request(client), throwsA(const UnexpectedResponse()));
        });

        test('AC-N2 is an $UnexpectedResponse when its JSON is not an '
            'object', () {
          final client = PokeApiClient(httpClient: _answering('[]'));

          expect(request(client), throwsA(const UnexpectedResponse()));
        });

        test('AC-N2 is an $UnexpectedResponse when a field is missing', () {
          final client = PokeApiClient(httpClient: _answering('{}'));

          expect(request(client), throwsA(const UnexpectedResponse()));
        });

        test('is decoded by the function that the client was given', () async {
          final decoded = <String>[];
          final client = PokeApiClient(
            httpClient: _answering('the body'),
            decodeJson: (body) async {
              decoded.add(body);
              return <String, dynamic>{};
            },
          );

          await expectLater(
            request(client),
            throwsA(const UnexpectedResponse()),
          );
          expect(decoded, equals(['the body']));
        });
      });
    }
  });
}
