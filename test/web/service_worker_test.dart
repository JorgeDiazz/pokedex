import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/service_worker.dart' hide main;
import '../../tool/service_worker.dart' as generator show main;

/// The files of a release build of the app, as `--web-content-hash` lists
/// them in its precache manifest.
const _build = <String>[
  'assets/AssetManifest.bin.c6722546.json',
  'assets/AssetManifest.eb41316f.bin',
  'assets/FontManifest.e9b101f9.json',
  'assets/NOTICES.56dcea03',
  'assets/fonts/MaterialIcons-Regular.e5970837.otf',
  'assets/fonts/fallback/Roboto-Regular.79e85140.ttf',
  _recursive,
  'assets/shaders/ink_sparkle.2dca5ab9.frag',
  'canvaskit/canvaskit.js',
  'canvaskit/canvaskit.wasm',
  'canvaskit/chromium/canvaskit.js',
  'canvaskit/chromium/canvaskit.wasm',
  'canvaskit/skwasm.js',
  'canvaskit/skwasm.wasm',
  'canvaskit/skwasm_heavy.js',
  'canvaskit/skwasm_heavy.wasm',
  'drift_worker.js',
  'favicon.png',
  'flutter_bootstrap.js',
  'icons/Icon-192.png',
  'index.html',
  'main.dart.0037f7c2.mjs',
  'main.dart.b011fc5c.js',
  'main.dart.c326a2a4.wasm',
  'manifest.json',
  'sqlite3.wasm',
  'version.json',
];

/// The font of the app, as the build names it.
const _recursive =
    'assets/packages/app_ui/assets/fonts/recursive/Recursive-Subset.8daca82b.ttf';

/// A precache manifest of version 1 that lists [files], each with [hash].
String _manifestOf(List<String> files, {String hash = '0123abcd'}) =>
    jsonEncode({
      'version': 1,
      'entries': [
        for (final file in files)
          {'url': file, 'hash': hash, 'size': 1, 'urlHashed': false},
      ],
    });

/// The build that [worker] holds, as the generator wrote it.
Map<String, Object?> _buildOf(String worker) =>
    jsonDecode(_buildIn.firstMatch(worker)![1]!) as Map<String, Object?>;

final _buildIn = RegExp(
  r'^const BUILD = (\{.*?\});$',
  multiLine: true,
  dotAll: true,
);

void main() {
  group('serviceWorkerFor', () {
    final template = File('tool/service_worker.js').readAsStringSync();
    const hosting = '{"hosting": {"public": "build/web"}}';

    test('AC-O11 saves at install what the app needs to start in any '
        'browser', () {
      final build = _buildOf(
        serviceWorkerFor(_manifestOf(_build), template, hosting),
      );

      expect(
        build['precache'],
        equals([
          'assets/AssetManifest.bin.c6722546.json',
          'assets/AssetManifest.eb41316f.bin',
          'assets/FontManifest.e9b101f9.json',
          'assets/fonts/MaterialIcons-Regular.e5970837.otf',
          'assets/fonts/fallback/Roboto-Regular.79e85140.ttf',
          _recursive,
          'assets/shaders/ink_sparkle.2dca5ab9.frag',
          'drift_worker.js',
          'favicon.png',
          'flutter_bootstrap.js',
          'icons/Icon-192.png',
          'index.html',
          'manifest.json',
          'sqlite3.wasm',
          'version.json',
        ]),
      );
    });

    test('AC-O11 leaves for when a page asks for them the variants of the '
        'engine and of the compiled app, and the licenses', () {
      final build = _buildOf(
        serviceWorkerFor(_manifestOf(_build), template, hosting),
      );

      expect(
        build['onDemand'],
        equals([
          'assets/NOTICES.56dcea03',
          'canvaskit/canvaskit.js',
          'canvaskit/canvaskit.wasm',
          'canvaskit/chromium/canvaskit.js',
          'canvaskit/chromium/canvaskit.wasm',
          'canvaskit/skwasm.js',
          'canvaskit/skwasm.wasm',
          'canvaskit/skwasm_heavy.js',
          'canvaskit/skwasm_heavy.wasm',
          'main.dart.0037f7c2.mjs',
          'main.dart.b011fc5c.js',
          'main.dart.c326a2a4.wasm',
        ]),
      );
    });

    test('AC-O11 never saves the worker that an earlier run left in the '
        'build', () {
      final manifest = _manifestOf(['index.html', 'service_worker.js']);

      final build = _buildOf(serviceWorkerFor(manifest, template, hosting));

      expect(build['precache'], equals(['index.html']));
      expect(build['onDemand'], isEmpty);
    });

    test('AC-O11 names the same cache for the same build and worker', () {
      final manifest = _manifestOf(_build);

      expect(
        _buildOf(serviceWorkerFor(manifest, template, hosting))['version'],
        equals(
          _buildOf(serviceWorkerFor(manifest, template, hosting))['version'],
        ),
      );
    });

    test('AC-O11 names another cache when a file of the build changes', () {
      final before = serviceWorkerFor(_manifestOf(_build), template, hosting);
      final after = serviceWorkerFor(
        _manifestOf(_build, hash: '4567cdef'),
        template,
        hosting,
      );

      expect(
        _buildOf(after)['version'],
        isNot(equals(_buildOf(before)['version'])),
      );
    });

    test('AC-O11 names another cache when the worker changes', () {
      final manifest = _manifestOf(_build);

      final before = serviceWorkerFor(manifest, template, hosting);
      final after = serviceWorkerFor(
        manifest,
        '$template\n// Changed.\n',
        hosting,
      );

      expect(
        _buildOf(after)['version'],
        isNot(equals(_buildOf(before)['version'])),
      );
    });

    test('AC-O11 names another cache when the hosting changes, so that no '
        'page keeps the headers of the one before', () {
      final manifest = _manifestOf(_build);

      final before = serviceWorkerFor(manifest, template, hosting);
      final after = serviceWorkerFor(
        manifest,
        template,
        '{"hosting": {"public": "build/web", "headers": []}}',
      );

      expect(
        _buildOf(after)['version'],
        isNot(equals(_buildOf(before)['version'])),
      );
    });

    test('AC-O11 writes the template as it is but for the line of the '
        'build', () {
      final worker = serviceWorkerFor(_manifestOf(_build), template, hosting);

      expect(worker.replaceFirst(_buildIn, buildLine), equals(template));
    });

    test('AC-O11 rejects a manifest of another version', () {
      final manifest = jsonEncode({'version': 2, 'entries': <Object>[]});

      expect(
        () => serviceWorkerFor(manifest, template, hosting),
        throwsFormatException,
      );
    });

    test('AC-O11 rejects a build without index.html, which every page of '
        'the app is answered with', () {
      expect(
        () => serviceWorkerFor(
          _manifestOf(['flutter_bootstrap.js']),
          template,
          hosting,
        ),
        throwsFormatException,
      );
    });

    test('AC-O11 rejects a template without the line of the build', () {
      expect(
        () => serviceWorkerFor(_manifestOf(_build), '// No build.\n', hosting),
        throwsArgumentError,
      );
    });

    // The browser tests register these workers: they run exactly what the
    // generator writes for the hosting of firebase.json. After a change of
    // either, write them again with `dart run tool/service_worker.dart` on a
    // folder that holds the manifest as precache_manifest.json, and copy its
    // service_worker.js.
    for (final (manifest, worker) in [
      ('precache_manifest.json', 'service_worker.js'),
      ('next_manifest.json', 'next_service_worker.js'),
    ]) {
      test('AC-O11 writes for the fixture build in $manifest the $worker '
          'that the browser tests run', () {
        const fixture = 'test/web/fixture';

        expect(
          File('$fixture/$worker').readAsStringSync(),
          equals(
            serviceWorkerFor(
              File('$fixture/$manifest').readAsStringSync(),
              template,
              File('firebase.json').readAsStringSync(),
            ),
          ),
        );
      });
    }
  });

  group('main', () {
    late Directory build;

    setUp(() => build = Directory.systemTemp.createTempSync('web_build'));

    tearDown(() => build.deleteSync(recursive: true));

    test('AC-O11 writes service_worker.js into the build it is given, for '
        'the hosting of firebase.json', () {
      final manifest = _manifestOf(_build);
      File('${build.path}/precache_manifest.json').writeAsStringSync(manifest);

      generator.main([build.path]);

      expect(
        File('${build.path}/service_worker.js').readAsStringSync(),
        equals(
          serviceWorkerFor(
            manifest,
            File('tool/service_worker.js').readAsStringSync(),
            File('firebase.json').readAsStringSync(),
          ),
        ),
      );
    });

    test('AC-O11 writes into build/web when it is given no build, as the '
        'workflows build it', () {
      // The repository as the script reads it, from the folder it runs in.
      final root = build.path;
      for (final file in ['tool/service_worker.js', 'firebase.json']) {
        File('$root/$file')
          ..createSync(recursive: true)
          ..writeAsStringSync(File(file).readAsStringSync());
      }
      File('$root/build/web/precache_manifest.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(_manifestOf(_build));
      final repository = Directory.current;
      addTearDown(() => Directory.current = repository);
      Directory.current = root;

      generator.main([]);

      expect(File('build/web/service_worker.js').existsSync(), isTrue);
    });
  });
}
