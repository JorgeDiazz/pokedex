// Writes the service worker of the web build (decision 0004, AC-O11).
//
// Flutter 3.50 writes no service worker that keeps the app, so the app
// brings its own: `tool/service_worker.js`, with the files of the build
// filled in from the precache manifest that `--web-content-hash` writes.
// The workflows that build the web app run it right after the build:
//
//     flutter build web --release --wasm --no-web-resources-cdn \
//       --web-content-hash
//     dart run tool/service_worker.dart build/web

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// The line of the template that receives the files of the build.
const buildLine = "const BUILD = { version: '', precache: [], onDemand: [] };";

/// The files of a build that are saved only once a page asks for them.
///
/// Each browser loads one variant of the engine and of the compiled app: the
/// variants of the engine alone weigh 36 MB. The licenses are shown by no
/// screen. Everything else is what the app needs to start, and is saved when
/// the worker installs.
final onDemandFiles = [
  RegExp('^canvaskit/'),
  RegExp(r'^main\.dart\.'),
  RegExp(r'^assets/NOTICES\.'),
];

/// The name of the worker in the build.
///
/// Flutter lists every file it finds in the build, so a worker written by an
/// earlier run is in the manifest of the next build. The worker is never one
/// of the files it saves.
const workerFile = 'service_worker.js';

/// The service worker of the build whose precache manifest is [manifest],
/// written from [template], for the site that [hosting] configures.
///
/// Its cache is named after a hash of the files of the build, of the template
/// and of [hosting], so that another build, another worker or other headers
/// never read the files of this one: the cache keeps every file with the
/// headers it arrived with.
///
/// Throws a [FormatException] when [manifest] is not a manifest of version 1
/// with an `index.html`, and an [ArgumentError] when [template] does not
/// have the [buildLine].
String serviceWorkerFor(String manifest, String template, String hosting) {
  final entries = switch (jsonDecode(manifest)) {
    {'version': 1, 'entries': final List<Object?> entries} => [
      for (final entry in entries)
        switch (entry) {
          {'url': workerFile} => null,
          {'url': final String url, 'hash': final String hash} => (
            url: url,
            hash: hash,
          ),
          _ => throw FormatException('an entry has no url or hash: $entry'),
        },
    ].nonNulls,
    _ => throw const FormatException('it is not a manifest of version 1'),
  };
  final files = [for (final entry in entries) entry.url];
  if (!files.contains('index.html')) {
    throw const FormatException('the build has no index.html');
  }
  if (!template.contains(buildLine)) {
    throw ArgumentError.value(template, 'template', 'has no "$buildLine"');
  }
  bool onDemand(String file) =>
      onDemandFiles.any((pattern) => pattern.hasMatch(file));
  final fingerprint = [
    for (final entry in entries) '${entry.url} ${entry.hash}',
    template,
    hosting,
  ].join('\n');
  final build = {
    'version': sha256
        .convert(utf8.encode(fingerprint))
        .toString()
        .substring(0, 16),
    'precache': [
      for (final file in files)
        if (!onDemand(file)) file,
    ],
    'onDemand': [
      for (final file in files)
        if (onDemand(file)) file,
    ],
  };
  return template.replaceFirst(
    buildLine,
    'const BUILD = ${const JsonEncoder.withIndent('  ').convert(build)};',
  );
}

/// Writes `service_worker.js` into the build at the first argument, by
/// default `build/web`, for the hosting of `firebase.json`.
void main(List<String> arguments) {
  final build = arguments.isEmpty ? 'build/web' : arguments.single;
  final manifest = File('$build/precache_manifest.json').readAsStringSync();
  final template = File('tool/service_worker.js').readAsStringSync();
  final hosting = File('firebase.json').readAsStringSync();
  File('$build/service_worker.js')
      .writeAsStringSync(serviceWorkerFor(manifest, template, hosting));
  stdout.writeln('Wrote $build/service_worker.js.');
}
