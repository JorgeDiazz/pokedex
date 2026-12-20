import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A PNG of one transparent pixel: the repository holds no image of a
/// Pokémon (G-U2).
final _pixel = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// The network of the end-to-end tests: PokéAPI and its image server,
/// answered inside the app from data made here, and a switch that takes the
/// whole network away (G-T7, decision 0007).
///
/// It replaces the network at its edge, the HTTP client and the
/// connectivity plugin: everything above them is the app as it ships.
class FakeNetwork {
  /// Creates a PokéAPI with [count] Pokémon, numbered from 1.
  new({this.count = 200});

  /// How many Pokémon the API lists.
  final int count;

  /// The offsets of the pages of the listing that were answered.
  final answeredPages = <int>{};

  /// The ids of the details that were answered.
  final answeredDetails = <int>{};

  var _online = true;

  final _reports = StreamController<List<ConnectivityResult>>.broadcast();

  /// The HTTP client of the app.
  late final http.Client client = MockClient(_answer);

  /// What the app hears from the system about the connection.
  late final Connectivity connectivity = _FakeConnectivity(this);

  /// Whether there is a network: without one every request fails as it
  /// would without a connection, and the system reports no network.
  bool get online => _online;

  set online(bool value) {
    _online = value;
    _reports.add(_status);
  }

  List<ConnectivityResult> get _status => [
    if (_online) ConnectivityResult.wifi else ConnectivityResult.none,
  ];

  /// The name of the Pokémon [id], which the app shows formatted.
  static String nameOf(int id) => 'fake-mon-$id';

  Future<http.Response> _answer(http.Request request) async {
    final url = request.url;
    if (!_online) throw http.ClientException('No network', url);
    if (url.host != 'pokeapi.co') return http.Response.bytes(_pixel, 200);
    final segments = url.pathSegments.where((segment) => segment.isNotEmpty);
    return switch (segments.toList()) {
      ['api', 'v2', 'pokemon'] => _page(url.queryParameters),
      ['api', 'v2', 'pokemon', final id] => _detail(int.parse(id)),
      _ => http.Response('', 404),
    };
  }

  http.Response _page(Map<String, String> query) {
    final limit = int.parse(query['limit']!);
    final offset = int.parse(query['offset']!);
    final end = offset + limit < count ? offset + limit : count;
    answeredPages.add(offset);
    return _json({
      'count': count,
      'next': end < count ? _api('pokemon?offset=$end&limit=$limit') : null,
      'previous': null,
      'results': [
        for (var id = offset + 1; id <= end; id++)
          {'name': nameOf(id), 'url': _api('pokemon/$id/')},
      ],
    });
  }

  http.Response _detail(int id) {
    if (id < 1 || id > count) return http.Response('', 404);
    answeredDetails.add(id);
    const stats = [
      ('hp', 45),
      ('attack', 49),
      ('defense', 49),
      ('special-attack', 65),
      ('special-defense', 65),
      ('speed', 45),
    ];
    return _json({
      'id': id,
      'name': nameOf(id),
      'height': 7,
      'weight': 69,
      'types': [
        {
          'type': {'name': 'grass'},
        },
        {
          'type': {'name': 'poison'},
        },
      ],
      'abilities': [
        {
          'ability': {'name': 'overgrow'},
          'is_hidden': false,
        },
        {
          'ability': {'name': 'chlorophyll'},
          'is_hidden': true,
        },
      ],
      'stats': [
        for (final (name, value) in stats)
          {
            'base_stat': value,
            'stat': {'name': name},
          },
      ],
      'sprites': {
        'other': {
          'official-artwork': {
            'front_default':
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
                'sprites/pokemon/other/official-artwork/$id.png',
          },
        },
      },
    });
  }

  static String _api(String path) => 'https://pokeapi.co/api/v2/$path';

  static http.Response _json(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
  );
}

/// What the system reports while [_network] is, or is not, online.
class _FakeConnectivity implements Connectivity {
  new(this._network);

  final FakeNetwork _network;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      _network._status;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _network._reports.stream;
}
