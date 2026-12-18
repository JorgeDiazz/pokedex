// Checks of the files that no compiler reads (G-P1).
//
// A workflow, the Hosting configuration or `.fvmrc` can be broken, and a
// workflow can be unsafe, without any other step of `tool/check.sh` noticing.
// This fails when a JSON or YAML file of the repository does not parse, and
// when a workflow uses an action that is not pinned to a commit, runs on
// `pull_request_target` or gives itself every permission:
//
//     dart run tool/config_files.dart

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// The files to check, as patterns for `git ls-files`.
///
/// The ones that are not YAML are JSON, whatever their name says.
const checkedFiles = ['*.json', '.firebaserc', '.fvmrc', '*.yml', '*.yaml'];

final _yaml = RegExp(r'\.ya?ml$');
final _pinned = RegExp(r'^[^@\s]+@[0-9a-f]{40}$');

/// Why the file at [path], whose content is [source], is broken or unsafe.
///
/// A workflow is a YAML file under `.github/workflows/`. A tag or a branch
/// can move to other code after a review, a commit cannot;
/// `pull_request_target` runs with the secrets of the repository on behalf
/// of a pull request; and `write-all` gives a job every permission at once.
List<String> problemsOf(String path, String source) {
  if (!_yaml.hasMatch(path)) {
    try {
      jsonDecode(source);
    } on FormatException catch (error) {
      return ['it is not valid JSON: ${error.message}'];
    }
    return [];
  }
  final Object? document;
  try {
    document = loadYaml(source);
  } on YamlException catch (error) {
    return ['it is not valid YAML: ${error.message}'];
  }
  if (!path.startsWith('.github/workflows/')) return [];
  return [
    for (final action in _valuesOf(document, 'uses'))
      if (action is! String ||
          !(action.startsWith('./') || _pinned.hasMatch(action)))
        '$action is not pinned to a commit',
    if (_eventsOf(document).contains('pull_request_target'))
      'it runs on pull_request_target',
    if (_valuesOf(document, 'permissions').contains('write-all'))
      'it gives itself write-all permissions',
  ];
}

/// Every value that [node] holds under [key], at any depth.
Iterable<Object?> _valuesOf(Object? node, String key) sync* {
  if (node is Map) {
    for (final MapEntry(key: name, :value) in node.entries) {
      if (name == key) yield value;
      yield* _valuesOf(value, key);
    }
  } else if (node is List) {
    for (final item in node) {
      yield* _valuesOf(item, key);
    }
  }
}

/// The events that start [workflow]: `on` is a name, a list or a map of them.
Iterable<Object?> _eventsOf(Object? workflow) => switch (workflow) {
  {'on': final Map<Object?, Object?> events} => events.keys,
  {'on': final List<Object?> events} => events,
  {'on': final event} => [event],
  _ => const [],
};

/// Checks every JSON and YAML file that git tracks or is about to track.
void main() {
  final files =
      (Process.runSync('git', [
                'ls-files',
                '--cached',
                '--others',
                '--exclude-standard',
                '--',
                ...checkedFiles,
              ]).stdout
              as String)
          .split('\n')
          .where((path) => path.isNotEmpty && File(path).existsSync())
          .toList();
  for (final path in files) {
    for (final problem in problemsOf(path, File(path).readAsStringSync())) {
      exitCode = 1;
      stdout.writeln('$path: $problem');
    }
  }
  if (exitCode == 0) {
    stdout.writeln('${files.length} configuration files are sound.');
  }
}
