@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart';

// The worker of the app runs here as the generator writes it, for a small
// build in test/web/fixture/. The page of these tests serves the folder
// test/, so that build has a URL, and the worker controls only its folder:
// the requests of the test runner never go through it. The pages of the
// build are iframes, whose requests do.

/// The URL of [path] in the fixture build.
String _url(String path) =>
    Uri.parse(window.location.href).resolve('fixture/$path').toString();

/// What the worker of the fixture build saves when it installs.
const _precache = [
  'assets/FontManifest.e9b101f9.json',
  'flutter_bootstrap.js',
  'index.html',
];

/// What the worker saves once the start of this browser is saved: every file
/// of the build that the page loaded is in the cache.
const _offline = '.offline';

/// A URL of another origin, where nothing answers: the API, for the worker.
const _api = 'http://localhost:1/api/v2/pokemon/25';

/// The cache that the worker [script] fills, named after its build.
Future<String> _cacheOf(String script) async {
  final response = await window.fetch(_url(script).toJS).toDart;
  final source = (await response.text().toDart).toDart;
  return 'pokedex-${RegExp('"version": "(.*)"').firstMatch(source)![1]}';
}

Future<List<String>> _cacheNames() async => [
  for (final name in (await window.caches.keys().toDart).toDart) name.toDart,
];

/// The paths in the fixture build of what the cache [name] holds.
Future<Set<String>> _saved(String name) async {
  final cache = await window.caches.open(name).toDart;
  return {
    for (final request in (await cache.keys().toDart).toDart)
      request.url.replaceFirst(_url(''), ''),
  };
}

/// The URLs of everything that the cache [name] holds.
Future<List<String>> _keys(String name) async {
  final cache = await window.caches.open(name).toDart;
  return [
    for (final request in (await cache.keys().toDart).toDart) request.url,
  ];
}

/// The URL of a Pokémon on a server of another origin that answers like
/// PokéAPI: with success and with CORS, so that a worker could save it.
///
/// The server runs outside the browser, on this machine, for as long as the
/// test does.
Future<String> _pokeApi() async {
  final server = spawnHybridCode('''
import 'dart:io';

Future<void> hybridMain(dynamic channel) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) {
    request.response
      ..headers.set('access-control-allow-origin', '*')
      ..headers.contentType = ContentType.json
      ..write('{"id": 25, "name": "pikachu"}')
      ..close();
  });
  channel.sink.add(server.port);
}
''');
  final port = await server.stream.first;
  return 'http://127.0.0.1:$port/api/v2/pokemon/25';
}

/// What the cache [name] answers for [url].
Future<String> _savedText(String name, String url) async {
  final cache = await window.caches.open(name).toDart;
  final response = (await cache.match(url.toJS).toDart)!;
  return (await response.text().toDart).toDart;
}

/// Puts [body] in the cache [name] as the answer for [url], a page when it
/// starts with a tag.
Future<void> _seed(String name, String url, String body) async {
  final cache = await window.caches.open(name).toDart;
  final type = body.startsWith('<') ? 'text/html' : 'text/plain';
  final headers = Headers()..set('content-type', type);
  await cache
      .put(url.toJS, Response(body.toJS, ResponseInit(headers: headers)))
      .toDart;
}

/// Waits until [condition] holds, for five seconds at most.
Future<void> _eventually(FutureOr<bool> Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!await condition()) {
    if (DateTime.now().isAfter(deadline)) fail('it never happened');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Registers the worker [script] of the fixture build, without waiting.
Future<ServiceWorkerRegistration> _registerOnly(String script) => window
    .navigator
    .serviceWorker
    .register(_url(script).toJS, RegistrationOptions(scope: _url('')))
    .toDart;

/// Registers the worker [script] and waits until it controls the build.
///
/// The server of these tests answers any .html with a page that runs a test,
/// so the saved index.html is put back to a plain page, like the one of the
/// fixture build.
Future<ServiceWorkerRegistration> _register(String script) async {
  final registration = await _registerOnly(script);
  await _eventually(() => registration.active?.state == 'activated');
  await _seed(
    await _cacheOf(script),
    _url('index.html'),
    '<!DOCTYPE html><title>fixture</title>',
  );
  return registration;
}

/// Tells the worker of [registration] that the page loaded [files] of the
/// build, as the bootstrap does after the first frame, and waits until it has
/// saved the start of this browser in [cache].
Future<void> _saveStart(
  ServiceWorkerRegistration registration,
  String cache, [
  List<String> files = const [],
]) async {
  registration.active!.postMessage(
    {'loaded': files.map(_url).toList()}.jsify(),
  );
  await _eventually(() async => (await _saved(cache)).contains(_offline));
}

/// What [page] gets when it asks for [url] with [method].
Future<String> _fetch(
  HTMLIFrameElement page,
  String url, {
  String method = 'GET',
}) async {
  final response = await page.contentWindow!
      .fetch(url.toJS, RequestInit(method: method))
      .toDart;
  return (await response.text().toDart).toDart;
}

/// What the global [name] of [page] holds, as Dart.
Object? _global(HTMLIFrameElement page, String name) =>
    (page.contentWindow! as JSObject)[name].dartify();

/// Stands in for the code of Flutter in the bootstrap: its loader only draws
/// the first frame, and the page writes down what the bootstrap registers
/// and what it sends to the worker, as JSON.
const _flutter = '''
window._flutter = {
  loader: { load() { dispatchEvent(new Event('flutter-first-frame')); } },
};
const register = ServiceWorkerContainer.prototype.register;
ServiceWorkerContainer.prototype.register = function (url, ...rest) {
  window.registered = new URL(url, document.baseURI).href;
  return register.call(this, url, ...rest);
};
const post = ServiceWorker.prototype.postMessage;
ServiceWorker.prototype.postMessage = function (message, ...rest) {
  window.posted = JSON.stringify(message);
  return post.call(this, message, ...rest);
};
''';

void main() {
  group('the service worker of the app', () {
    late List<HTMLIFrameElement> pages;
    late String cache;

    setUp(() async {
      pages = [];
      cache = await _cacheOf('service_worker.js');
    });

    tearDown(() async {
      for (final page in pages) {
        page.remove();
      }
      final container = window.navigator.serviceWorker;
      for (final registration
          in (await container.getRegistrations().toDart).toDart) {
        await registration.unregister().toDart;
      }
      for (final name in await _cacheNames()) {
        await window.caches.delete(name).toDart;
      }
    });

    /// Opens the page of the fixture build at [path].
    Future<HTMLIFrameElement> open(String path) async {
      final page = HTMLIFrameElement()..src = _url(path);
      pages.add(page);
      final loaded = page.onLoad.first;
      document.body!.append(page);
      await loaded;
      return page;
    }

    test('AC-O11 saves what the app needs to start when it installs, and '
        'nothing else', () async {
      await _register('service_worker.js');

      expect(await _saved(cache), unorderedEquals(_precache));
    });

    test('AC-O11 answers a deep link with the saved index.html once the '
        'start of this browser is saved', () async {
      final registration = await _register('service_worker.js');
      await _saveStart(registration, cache);
      // The network has no page at that path: only the worker can answer.
      await _seed(cache, _url('index.html'), '<title>saved</title>');

      final page = await open('pokemon/25');

      expect(page.contentDocument!.title, equals('saved'));
    });

    test('AC-O11 leaves a page to the network until the start of this '
        'browser is saved, so that offline it is the page of the browser and '
        'not an app without its engine', () async {
      await _register('service_worker.js');
      await _seed(cache, _url('index.html'), '<title>saved</title>');

      final page = await open('pokemon/25');

      expect(page.contentDocument!.title, isNot(equals('saved')));
    });

    test('AC-O11 leaves to the network a page whose name has an extension, '
        'as Hosting does', () async {
      final registration = await _register('service_worker.js');
      await _saveStart(registration, cache);
      await _seed(cache, _url('index.html'), '<title>saved</title>');

      final page = await open('missing.txt');

      expect(page.contentDocument!.title, isNot(equals('saved')));
    });

    test('AC-O11 answers a file of the build from its cache before asking '
        'the network', () async {
      await _register('service_worker.js');
      await _seed(cache, _url('flutter_bootstrap.js'), '// Saved.');
      final page = await open('');

      final body = await _fetch(page, _url('flutter_bootstrap.js'));

      expect(body, equals('// Saved.'));
    });

    test('AC-O11 saves a file of the build the first time a page asks for '
        'it', () async {
      await _register('service_worker.js');
      final page = await open('');

      await _fetch(page, _url('canvaskit/skwasm.js'));

      await _eventually(
        () async => (await _saved(cache)).contains('canvaskit/skwasm.js'),
      );
    });

    test(
      'AC-O11 leaves to the network what is not a file of the build',
      () async {
        await _register('service_worker.js');
        await _seed(cache, _url('precache_manifest.json'), 'saved');
        final page = await open('');

        final body = await _fetch(page, _url('precache_manifest.json'));

        expect(body, contains('"entries"'));
      },
    );

    test('0003 neither answers nor saves a request to another origin, like '
        'the ones to the API and to the sprites', () async {
      await _register('service_worker.js');
      await _seed(cache, _api, 'saved');
      final page = await open('');

      // Nothing listens at that origin: only the worker could answer.
      await expectLater(_fetch(page, _api), throwsA(anything));
      expect(await _saved(cache), unorderedEquals([..._precache, _api]));
    });

    test('AC-O11 saves the files of the build that the page loaded before it '
        'controlled it', () async {
      final registration = await _register('service_worker.js');

      registration.active!.postMessage(
        {
          'loaded': [
            _api,
            _url('precache_manifest.json'),
            _url('canvaskit/skwasm.js'),
          ],
        }.jsify(),
      );

      await _eventually(() async => (await _saved(cache)).contains(_offline));
      expect(
        await _saved(cache),
        unorderedEquals([..._precache, 'canvaskit/skwasm.js', _offline]),
      );
    });

    test('AC-O11 removes the caches of earlier builds when it takes over, '
        'and leaves the others', () async {
      await _seed('pokedex-0000000000000000', _url('index.html'), 'old');
      await _seed('another-app', _url('index.html'), 'other');

      await _register('service_worker.js');

      expect(await _cacheNames(), unorderedEquals([cache, 'another-app']));
    });

    test('AC-O11 saves for a new build the variants of the engine and of the '
        'app that the browser used with the earlier one', () async {
      const earlier = 'pokedex-0000000000000000';
      await _seed(earlier, _url('canvaskit/skwasm.js'), '// Earlier.');
      await _seed(earlier, _url('main.dart.11111111.mjs'), '// Earlier.');

      await _register('service_worker.js');

      expect(
        await _saved(cache),
        unorderedEquals([
          ..._precache,
          'canvaskit/skwasm.js',
          'main.dart.0037f7c2.mjs',
        ]),
      );
      expect(
        await _savedText(cache, _url('canvaskit/skwasm.js')),
        isNot(equals('// Earlier.')),
      );
    });

    test('0003 keeps no answer of another origin in any cache, like the ones '
        'of the API and of the sprites', () async {
      final api = await _pokeApi();
      final registration = await _register('service_worker.js');
      await _saveStart(registration, cache);
      final page = await open('');

      final response = await page.contentWindow!.fetch(api.toJS).toDart;
      // A worker would save it after answering, while the page goes on.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(response.ok, isTrue);
      final origin = Uri.parse(window.location.href).origin;
      final kept = [
        for (final name in await _cacheNames()) ...await _keys(name),
      ];
      expect(kept, everyElement(startsWith(origin)));
    });

    test('AC-O11 saves nothing that the network does not answer with '
        'success', () async {
      await _register('service_worker.js');
      final page = await open('');

      // Listed in the build, missing on the server.
      await _fetch(page, _url('canvaskit/canvaskit.js'));
      await _fetch(page, _url('canvaskit/skwasm.js'));

      await _eventually(
        () async => (await _saved(cache)).contains('canvaskit/skwasm.js'),
      );
      expect(await _saved(cache), isNot(contains('canvaskit/canvaskit.js')));
    });

    test('AC-O11 saves nothing of a warm-up with a file that the network does '
        'not answer with success', () async {
      final registration = await _register('service_worker.js');

      registration.active!.postMessage(
        {
          'loaded': [
            _url('canvaskit/canvaskit.js'),
            _url('canvaskit/skwasm.js'),
          ],
        }.jsify(),
      );
      await _saveStart(registration, cache, ['main.dart.0037f7c2.mjs']);

      expect(
        await _saved(cache),
        unorderedEquals([..._precache, 'main.dart.0037f7c2.mjs', _offline]),
      );
    });

    test('AC-O11 leaves pages to the network after a warm-up that could not '
        'save every file the page loaded', () async {
      final registration = await _register('service_worker.js');
      await _seed(cache, _url('index.html'), '<title>saved</title>');

      registration.active!.postMessage(
        {
          'loaded': [
            _url('canvaskit/canvaskit.js'),
            _url('canvaskit/skwasm.js'),
          ],
        }.jsify(),
      );
      // Long enough for the warm-up to fail: the first file is missing.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final page = await open('pokemon/25');

      expect(page.contentDocument!.title, isNot(equals('saved')));
    });

    test('AC-O11 answers with index.html a page, never a request of the '
        'page', () async {
      final registration = await _register('service_worker.js');
      await _saveStart(registration, cache);
      await _seed(cache, _url('index.html'), '<title>saved</title>');
      final page = await open('');

      final body = await _fetch(page, _url('pokemon/25'));

      expect(body, isNot(contains('saved')));
    });

    test('AC-O11 leaves to the network a request that is not a GET', () async {
      await _register('service_worker.js');
      await _seed(cache, _url('flutter_bootstrap.js'), '// Saved.');
      final page = await open('');

      final body = await _fetch(
        page,
        _url('flutter_bootstrap.js'),
        method: 'POST',
      );

      expect(body, isNot(equals('// Saved.')));
    });

    test('AC-O11 leaves to the network a file outside its folder, even one '
        'named like a file of the build', () async {
      await _register('service_worker.js');
      await _seed(cache, _url('flutter_bootstrap.js'), '// Saved.');
      final page = await open('');

      // A folder as long as the one of the build: a worker that only cut it
      // off would find the file.
      final body = await _fetch(page, _url('../outside/flutter_bootstrap.js'));

      expect(body, isNot(equals('// Saved.')));
    });

    test('AC-O11 takes over on the first visit the pages of its folder that '
        'were open before it', () async {
      final page = await open('missing.txt');
      ServiceWorker? controller() =>
          page.contentWindow!.navigator.serviceWorker.controller;
      expect(controller(), isNull);

      await _register('service_worker.js');

      await _eventually(() => controller() != null);
    });

    group('with the bootstrap of the app', () {
      // web/flutter_bootstrap.js, linked next to these tests, runs in a page
      // of the build with [_flutter] in place of the code of Flutter.
      Future<HTMLIFrameElement> openApp() async {
        final registration = await _register('service_worker.js');
        await _saveStart(registration, cache);
        final template = await window.fetch('flutter_bootstrap.js'.toJS).toDart;
        final bootstrap = (await template.text().toDart).toDart
            .replaceFirst('{{flutter_js}}', _flutter)
            .replaceFirst('{{flutter_build_config}}', '');
        await _seed(cache, _url('flutter_bootstrap.js'), bootstrap);
        await _seed(
          cache,
          _url('index.html'),
          '<!DOCTYPE html><script src="flutter_bootstrap.js"></script>',
        );
        return await open('');
      }

      test('AC-O11 registers the service worker of the app after the first '
          'frame', () async {
        final page = await openApp();

        await _eventually(() => _global(page, 'registered') != null);
        expect(_global(page, 'registered'), equals(_url('service_worker.js')));
      });

      test('AC-O11 tells the worker the files that the page loaded', () async {
        final page = await openApp();

        await _eventually(() => _global(page, 'posted') != null);
        expect(
          jsonDecode(_global(page, 'posted')! as String),
          isA<Map<String, Object?>>().having(
            (message) => message['loaded'],
            'loaded',
            contains(_url('flutter_bootstrap.js')),
          ),
        );
      });
    });

    test('AC-O11 counts as saved the start of a new build when the start of '
        'the earlier one was', () async {
      const earlier = 'pokedex-0000000000000000';
      await _seed(earlier, _url('canvaskit/skwasm.js'), '// Earlier.');
      await _seed(earlier, _url(_offline), '');

      await _register('service_worker.js');

      expect(await _saved(cache), contains(_offline));
    });

    test('AC-O11 takes over with a new build only once no page runs the '
        'earlier one', () async {
      final next = await _cacheOf('next_service_worker.js');
      await _register('service_worker.js');
      final page = await open('');

      final registration = await _registerOnly('next_service_worker.js');
      await _eventually(() => registration.waiting?.state == 'installed');

      expect(await _cacheNames(), unorderedEquals([cache, next]));

      page.remove();
      await _eventually(
        () =>
            registration.active?.scriptURL == _url('next_service_worker.js') &&
            registration.active?.state == 'activated',
      );
      expect(await _cacheNames(), equals([next]));
    });
  });
}
