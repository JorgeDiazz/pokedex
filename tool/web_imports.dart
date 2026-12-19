// What the web build imports (G-A8).
//
// `flutter analyze` and the tests run on the VM, where `dart:io` and
// `dart:ffi` exist, so a native library that reaches the web build passes
// them: `dart:ffi` breaks only `flutter build web`, and `dart:io` even
// compiles there and fails when it runs. This follows the imports from
// `lib/main.dart` through the packages of the workspace, taking the branch
// of the web of each conditional import, and fails on a library that exists
// only on Android and iOS:
//
//     dart run tool/web_imports.dart
//
// It reads the code of the workspace only. What a package from pub.dev
// imports is its own business: it chooses its platforms with conditional
// imports, and the build of the web, which the preview workflow runs, is
// what checks them.
//
// The code of each platform lives only in `lib/app/` (decision 0001), so it
// fails too on a file only for the web, `*_web.dart`, or a conditional
// import anywhere else in the `lib/` of the app or of a package.

import 'dart:io';

import 'package:yaml/yaml.dart';

/// Libraries that exist only on Android and iOS, or work only there.
const nativeOnlyLibraries = [
  'dart:cli',
  'dart:ffi',
  'dart:io',
  'dart:isolate',
  'dart:mirrors',
  'package:drift/isolate.dart',
  'package:drift/native.dart',
  'package:http/io_client.dart',
  'package:path_provider/',
  'package:sqlite3/open.dart',
  'package:sqlite3/sqlite3.dart',
];

/// The libraries whose `dart.library.*` condition holds on the web.
const _webLibraries = {
  'async',
  'collection',
  'convert',
  'core',
  'developer',
  'html',
  'js',
  'js_interop',
  'js_interop_unsafe',
  'js_util',
  'math',
  'typed_data',
  'ui',
  'ui_web',
};

final _directive = RegExp(
  r'^\s*(?:import|export|part)\s+([^;]*);',
  multiLine: true,
);
final _uri = RegExp('''^['"]([^'"]+)['"]''');
final _branch = RegExp(
  r'''if\s*\(\s*dart\.library\.(\w+)\s*\)\s*['"]([^'"]+)['"]''',
);

/// One line per import of a [nativeOnlyLibraries] library in the code that
/// the web build of the app at [root] reaches from `lib/main.dart`.
List<String> nativeImportsOnTheWeb(Directory root) {
  final packages = _workspacePackages(root);
  final found = <String>[];
  final seen = <String>{};
  final pending = ['lib/main.dart'];
  while (pending.isNotEmpty) {
    final path = pending.removeLast();
    final file = File('${root.path}/$path');
    if (!seen.add(path) || !file.existsSync()) continue;
    for (final uri in _webImportsOf(file.readAsStringSync())) {
      if (nativeOnlyLibraries.any(uri.startsWith)) {
        found.add('$path imports $uri');
      } else if (_resolve(uri, path, packages) case final next?) {
        pending.add(next);
      }
    }
  }
  return found..sort();
}

/// Every library that [source] imports, exports or takes a part of, with
/// every branch of a conditional import, in their order.
///
/// Comments and strings outside the directives do not count: an import
/// written in a comment imports nothing.
List<String> importsOf(String source) => [
  for (final body in _directivesOf(source))
    if (_uri.firstMatch(body)?.group(1) case final uri?) ...[
      uri,
      for (final branch in _branch.allMatches(body)) branch.group(2)!,
    ],
];

/// One line for each file of the `lib/` of the app at [root], or of a
/// package of its workspace, that holds code of a platform outside
/// `lib/app/`: a file only for the web, or one that chooses its code by
/// platform with a conditional import.
List<String> platformCodeOutsideApp(Directory root) {
  final found = <String>[];
  for (final lib in _workspacePackages(root).values) {
    final directory = Directory('${root.path}/$lib');
    if (!directory.existsSync()) continue;
    for (final file in directory.listSync(recursive: true).whereType<File>()) {
      final path = file.path.substring(root.path.length + 1);
      if (!path.endsWith('.dart') || path.startsWith('lib/app/')) continue;
      if (path.endsWith('_web.dart')) {
        found.add('$path is code only for the web outside lib/app/');
      } else if (_directivesOf(file.readAsStringSync()).any(_branch.hasMatch)) {
        found.add('$path chooses its code by platform outside lib/app/');
      }
    }
  }
  return found..sort();
}

/// The bodies of the directives of [source], without its comments.
Iterable<String> _directivesOf(String source) => _directive
    .allMatches(_withoutComments(source))
    .map((directive) => directive.group(1)!.trim())
    .where((body) => !body.startsWith('of '));

final _quote = RegExp("'''|\"\"\"|'|\"");

/// [source] with its comments left out and its strings kept, so that what
/// looks like an import inside a comment is not one.
// ponytail: a raw string that ends in a backslash reads as an escape. No
// directive has one.
String _withoutComments(String source) {
  final out = StringBuffer();
  String? quote;
  var index = 0;
  while (index < source.length) {
    if (quote != null) {
      final closes = source.startsWith(quote, index);
      final step = closes
          ? quote.length
          : (source.startsWith(r'\', index) ? 2 : 1);
      if (closes) quote = null;
      out.write(
        source.substring(index, (index + step).clamp(0, source.length)),
      );
      index += step;
    } else if (source.startsWith('//', index)) {
      final end = source.indexOf('\n', index);
      index = end < 0 ? source.length : end;
    } else if (source.startsWith('/*', index)) {
      final end = source.indexOf('*/', index);
      final stop = end < 0 ? source.length : end + 2;
      out.write('\n' * '\n'.allMatches(source.substring(index, stop)).length);
      index = stop;
    } else if (_quote.matchAsPrefix(source, index)?.group(0) case final open?) {
      quote = open;
      out.write(open);
      index += open.length;
    } else {
      out.write(source[index]);
      index++;
    }
  }
  return out.toString();
}

/// The URI that each directive of [source] takes on the web: the first
/// branch whose condition holds there, or the default one.
Iterable<String> _webImportsOf(String source) sync* {
  for (final body in _directivesOf(source)) {
    final uri = _uri.firstMatch(body)?.group(1);
    if (uri == null) continue;
    final branch = _branch
        .allMatches(body)
        .where((branch) => _webLibraries.contains(branch.group(1)))
        .firstOrNull;
    yield branch?.group(2) ?? uri;
  }
}

/// The path from the root of [uri], imported from the file at [from], when
/// it is code of the workspace.
String? _resolve(String uri, String from, Map<String, String> packages) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    final [name, ...rest] = uri.substring('package:'.length).split('/');
    final lib = packages[name];
    return lib == null ? null : '$lib/${rest.join('/')}';
  }
  return Uri.parse(from).resolve(uri).path;
}

/// The directory of the `lib/` of the app and of each package of its
/// workspace, from the root, by the name of the package.
Map<String, String> _workspacePackages(Directory root) {
  YamlMap pubspecOf(String directory) =>
      loadYaml(File('${root.path}/$directory/pubspec.yaml').readAsStringSync())
          as YamlMap;
  final app = pubspecOf('.');
  return {
    app['name'] as String: 'lib',
    for (final package in (app['workspace'] as YamlList? ?? []).cast<String>())
      pubspecOf(package)['name'] as String: '$package/lib',
  };
}

void main() {
  final found = [
    ...nativeImportsOnTheWeb(Directory.current),
    ...platformCodeOutsideApp(Directory.current),
  ];
  for (final line in found) {
    stdout.writeln('FAIL $line');
  }
  if (found.isNotEmpty) {
    stdout.writeln(
      'Choose the code of each platform with a conditional import, and only '
      'in lib/app/ (G-A8).',
    );
    exitCode = 1;
  }
}
