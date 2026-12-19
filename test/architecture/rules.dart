import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// A Dart file of the repository: its path from the root and its content.
typedef Source = ({String path, String content});

final _directive = RegExp(r'^\s*(?:import|export)\s[^;]*;', multiLine: true);
final _uri = RegExp('''['"]([^'"]+)['"]''');
final _generated = RegExp(r'\.g\.dart$|\.steps\.dart$|(^|/)lib/l10n/gen/');
final _interpolation = RegExp(r'\$\{[^}]*\}|\$\w+');
final _literal = RegExp(r'''(['"])((?:\\.|(?!\1).)*)\1''');
final _letter = RegExp(r'\p{L}', unicode: true);
final _lineToSkip = RegExp(r'^\s*(?://|import\s|export\s|part\s)');
final _colorLiteral = RegExp(r'\bColor(?:\.from\w*)?\(|\bColors\.');
final _fontSizeLiteral = RegExp(r'\bfontSize:\s*\d');
final _spacingOrRadius = RegExp(
  r'\b(?:EdgeInsets|BorderRadius)(?:Directional)?\.\w+\(|\bRadius\.\w+\(',
);
final _numericLiteral = RegExp(r'(?<![\w.])\d');

/// Everything a Cubit may import: `package:bloc`, the domain and what gives
/// its states value equality (AC-S2, G-A4).
///
/// The test of each Cubit checks its own folder against this list.
const cubitImports = [
  'dart:async',
  'package:bloc/',
  'package:equatable/',
  'package:pokedex_domain/',
];

/// The hand-written Dart files under [directories] of [root].
List<Source> sourcesIn(Directory root, List<String> directories) => [
  for (final directory in directories)
    if (Directory('${root.path}/$directory').existsSync())
      for (final file
          in Directory('${root.path}/$directory')
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart')))
        (
          path: file.path.substring(root.path.length + 1),
          content: file.readAsStringSync(),
        ),
]..removeWhere((source) => _generated.hasMatch(source.path));

/// The URIs that [content] imports or exports, with every URI that a
/// conditional import chooses between.
List<String> importsOf(String content) => [
  for (final directive in _directive.allMatches(content))
    for (final uri in _uri.allMatches(directive.group(0)!)) uri.group(1)!,
];

/// One line per import in [sources] that starts with any of [forbidden].
List<String> forbiddenImports(
  Iterable<Source> sources,
  Iterable<String> forbidden,
) => [
  for (final source in sources)
    for (final uri in importsOf(source.content))
      if (forbidden.any(uri.startsWith)) '${source.path} imports $uri',
];

/// One line per import in [sources] that starts with none of [allowed].
///
/// A list of what is allowed also rejects what nobody thought of forbidding.
/// A relative import stays in its package, and is allowed, unless it climbs
/// out of it with `..`.
List<String> importsOutside(
  Iterable<Source> sources,
  Iterable<String> allowed,
) => [
  for (final source in sources)
    for (final uri in importsOf(source.content))
      if (!allowed.any(uri.startsWith) &&
          (uri.contains(':') || uri.contains('..')))
        '${source.path} imports $uri',
];

/// The `package:` and `dart:` prefixes that import any of [packages].
Iterable<String> importPrefixes(Iterable<String> packages) =>
    packages.map((package) => 'package:$package/');

/// The names under `dependencies` in the content of a `pubspec.yaml`.
Set<String> dependenciesOf(String pubspec) {
  final dependencies = (loadYaml(pubspec) as YamlMap)['dependencies'];
  return {...?(dependencies as YamlMap?)?.keys.cast<String>()};
}

/// The root directory of every package that [root] resolves, by name.
///
/// It is read from the package configuration that `pub get` writes.
Map<String, Directory> packageRoots(Directory root) {
  final configFile = File('${root.path}/.dart_tool/package_config.json');
  final config = jsonDecode(configFile.readAsStringSync());
  final packages = (config as Map<String, dynamic>)['packages'] as List;
  return {
    for (final package in packages.cast<Map<String, dynamic>>())
      package['name'] as String: Directory.fromUri(
        configFile.uri.resolve('${package['rootUri']}/'),
      ),
  };
}

/// The [dependencies] whose own `pubspec.yaml` depends on Flutter.
///
/// That is what a Flutter plugin, or any package that needs Flutter, does.
List<String> flutterDependents(
  Iterable<String> dependencies,
  Map<String, Directory> packageRoots,
) => [
  for (final name in dependencies)
    if (name == 'flutter' ||
        dependenciesOf(
          File('${packageRoots[name]!.path}/pubspec.yaml').readAsStringSync(),
        ).contains('flutter'))
      name,
];

/// The first path segment of [path] after `lib/`, when it is a directory.
String? featureOf(String path) {
  final segments = path.split('/');
  return segments.length > 2 && segments.first == 'lib' ? segments[1] : null;
}

/// One line per import of [sources] that crosses from a feature to another
/// feature or to `lib/app/`, where the routes live.
///
/// A feature may only import itself and the translations in `lib/l10n/`.
List<String> crossFeatureImports(Iterable<Source> sources, String package) => [
  for (final source in sources)
    if (featureOf(source.path) case final feature?
        when feature != 'app' && feature != 'l10n')
      for (final uri in importsOf(source.content))
        if (uri.startsWith('package:$package/') &&
            !uri.startsWith('package:$package/$feature/') &&
            !uri.startsWith('package:$package/l10n/'))
          '${source.path} imports $uri',
];

/// One line per string literal with letters in the views of [sources].
///
/// A view is a file inside a `view/` directory. Directives, comments and
/// interpolated values are not text of the interface, so they do not count.
List<String> hardcodedTexts(Iterable<Source> sources) => [
  for (final source in sources)
    if (source.path.split('/').contains('view'))
      for (final (index, line) in source.content.split('\n').indexed)
        if (!_lineToSkip.hasMatch(line))
          for (final match in _literal.allMatches(
            line.replaceAll(_interpolation, ''),
          ))
            if (_letter.hasMatch(match.group(2)!))
              '${source.path}:${index + 1} has the text ${match.group(0)}',
];

/// The paths of the [sources] that mention the number [value].
List<String> filesMentioning(Iterable<Source> sources, int value) => [
  for (final source in sources)
    if (RegExp('\\b$value\\b').hasMatch(source.content)) source.path,
];

/// One line per color or text size written as a literal in [sources].
List<String> literalStyles(Iterable<Source> sources) => [
  for (final source in sources)
    for (final (index, line) in source.content.split('\n').indexed)
      if (!_lineToSkip.hasMatch(line))
        for (final pattern in [_colorLiteral, _fontSizeLiteral])
          if (pattern.firstMatch(line) case final match?)
            '${source.path}:${index + 1} has the literal ${match.group(0)}',
];

/// The text between the parenthesis that opens at [open] and its match.
String _argumentsAt(String code, int open) {
  var depth = 0;
  for (var index = open; index < code.length; index++) {
    if (code[index] == '(') depth++;
    if (code[index] == ')' && --depth == 0) {
      return code.substring(open + 1, index);
    }
  }
  return code.substring(open + 1);
}

/// One line per `EdgeInsets`, `BorderRadius` or `Radius` of [sources] that
/// takes a number instead of a token, wherever in the call the number is.
List<String> literalSpacings(Iterable<Source> sources) {
  final found = <String>{};
  for (final source in sources) {
    final code = source.content
        .split('\n')
        .map((line) => _lineToSkip.hasMatch(line) ? '' : line)
        .join('\n');
    for (final match in _spacingOrRadius.allMatches(code)) {
      if (_numericLiteral.hasMatch(_argumentsAt(code, match.end - 1))) {
        final start = code.substring(0, match.start);
        found.add(
          '${source.path}:${'\n'.allMatches(start).length + 1} '
          'has a spacing or a radius written as a number',
        );
      }
    }
  }
  return found.toList();
}

final _durationOrCurve = {
  RegExp(r'\bDuration\('): 'a duration',
  RegExp(r'\bCurves\.\w+'): 'a curve',
};

/// A call or an argument of a view whose numbers are measures.
final _viewMeasure = RegExp(
  r'\bSize(?:\.\w+)?\(|\bBoxConstraints(?:\.\w+)?\('
  r'|\b(?:width|height|minWidth|maxWidth|minHeight|maxHeight|dimension'
  '|widthFactor|heightFactor):',
);

/// A constant that a view declares with a number.
final _numericConstant = RegExp(r'\bconst\s+(?:\w+\s+)?\w+\s*=\s*-?\d');

/// A number that multiplies or divides: a share of something measured, not
/// a measure.
final _factor = RegExp(r'[*/]\s*\d+(?:\.\d+)?');
final _number = RegExp(r'(?<![\w.])\d+(?:\.\d+)?');

/// Whether [argument] holds a number other than zero that is not a factor.
bool _hasMeasure(String argument) => _number
    .allMatches(argument.replaceAll(_factor, ''))
    .any((number) => double.parse(number[0]!) != 0);

/// What [code] passes from [start]: up to the parenthesis that closes a
/// call, or to the end of an argument.
String _argumentFrom(String code, int start, {required bool call}) {
  var depth = call ? 1 : 0;
  for (var index = start; index < code.length; index++) {
    final character = code[index];
    if ('([{'.contains(character)) depth++;
    if (')]}'.contains(character)) depth--;
    if (depth < 0 || (depth == 0 && (call || ',;'.contains(character)))) {
      return code.substring(start, index);
    }
  }
  return code.substring(start);
}

/// One line per duration, curve, size or numeric constant that a view of
/// [sources] writes instead of taking it from `app_ui` (G-U4, G-U7).
///
/// It is the check that `app_ui` runs on its own widgets, made for views: a
/// view writes no measure, even as a constant of its own. Comments do not
/// count, a zero is not a measure, and a number that multiplies or divides
/// is a share, not a measure.
List<String> literalMeasures(Iterable<Source> sources) {
  final found = <(String, int, String)>{};
  for (final source in sources) {
    if (!source.path.split('/').contains('view')) continue;
    final code = source.content
        .split('\n')
        .map((line) => _lineToSkip.hasMatch(line) ? '' : line)
        .join('\n');
    int lineAt(int offset) =>
        '\n'.allMatches(code.substring(0, offset)).length + 1;
    for (final MapEntry(key: pattern, value: what)
        in _durationOrCurve.entries) {
      for (final match in pattern.allMatches(code)) {
        found.add((source.path, lineAt(match.start), 'has $what'));
      }
    }
    for (final match in _viewMeasure.allMatches(code)) {
      final call = match[0]!.endsWith('(');
      if (_hasMeasure(_argumentFrom(code, match.end, call: call))) {
        found.add((source.path, lineAt(match.start), 'has a measure'));
      }
    }
    for (final match in _numericConstant.allMatches(code)) {
      found.add((source.path, lineAt(match.start), 'has a numeric constant'));
    }
  }
  final sorted = found.toList()
    ..sort(
      (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
    );
  return [for (final (path, line, what) in sorted) '$path:$line $what'];
}
