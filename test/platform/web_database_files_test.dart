import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import '../architecture/rules.dart';

/// The versions that the files of the database in web/ were taken for.
///
/// The worker speaks the protocol of drift, and the WebAssembly is the
/// SQLite that the sqlite3 package of that release expects. Updating either
/// package fails here until web/ takes the files of the new release and
/// these versions say so.
const _takenFor = {'drift': '2.36.0', 'sqlite3': '3.9.3'};

void main() {
  group('the files of the database in web/', () {
    // The package of drift carries the worker and the SQLite of its release,
    // the same files that its release on GitHub publishes.
    final drift = packageRoots(Directory.current)['drift']!;
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final resolved = {
      for (final name in _takenFor.keys)
        name: ((lock['packages'] as YamlMap)[name] as YamlMap)['version'],
    };

    for (final (served, packaged) in [
      ('drift_worker.js', 'drift_worker.js'),
      ('sqlite3.wasm', 'extension/devtools/build/sqlite3.wasm'),
    ]) {
      test('AC-O11 serve the $served of the drift and the sqlite3 that the '
          'app resolves', () {
        final bytes = File('web/$served').readAsBytesSync();

        expect(resolved, equals(_takenFor));
        expect(bytes, equals(File('${drift.path}$packaged').readAsBytesSync()));
      });
    }
  });
}
