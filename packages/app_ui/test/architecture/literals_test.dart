import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A Dart file of the package: its path inside it and its content.
typedef Source = ({String path, String content});

/// Where the tokens live: the only files that may write these values.
const _tokens = 'lib/src/tokens/';

/// Where the previews live. They stage a component with the width of a
/// phone and sample data, and never reach the app, so they may write them.
const _previews = 'lib/src/previews/';

final _lineToSkip = RegExp(r'^\s*(?://|import\s|export\s|part\s)');

/// What is wrong with each literal, by the pattern that finds it.
final _literals = {
  RegExp(r'\bDuration\('): 'a duration',
  RegExp(r'\bCurves\.\w+'): 'a curve',
  RegExp(r'\bColor(?:\.from\w*)?\(|\bColors\.\w+'): 'a color',
};

/// A call or an argument whose numbers have to be tokens.
final _measured = RegExp(
  r'\b(?:EdgeInsets|BorderRadius)(?:Directional)?\.\w+\(|\bRadius\.\w+\('
  r'|\bSize(?:\.\w+)?\('
  r'|\b(?:fontSize|width|height|dimension|(?:min|max)(?:Width|Height)):',
);

/// The calls where a `height` is the height of a line of text, a share of
/// its size and not a measure.
final _textStyle = RegExp(r'\b(?:TextStyle|StrutStyle|copyWith)\s*$');

/// A number that multiplies or divides: a share of something measured, not
/// a measure.
final _factor = RegExp(r'[*/]\s*\d+(?:\.\d+)?');
final _number = RegExp(r'(?<![\w.])\d+(?:\.\d+)?');

List<Source> _sourcesOf(String directory) => [
  for (final file in Directory(directory).listSync(recursive: true))
    if (file is File && file.path.endsWith('.dart'))
      (path: file.path, content: file.readAsStringSync()),
];

/// What [code] passes from [start]: up to the parenthesis that closes a
/// call, or to the end of an argument.
String _argumentAt(String code, int start, {required bool call}) {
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

/// [line] without a comment at its end, unless the `//` is inside a
/// string.
String _withoutComment(String line) {
  String? quote;
  for (var index = 0; index < line.length; index++) {
    final character = line[index];
    if (quote != null) {
      if (character == r'\') index++;
      if (character == quote) quote = null;
    } else if (character == "'" || character == '"') {
      quote = character;
    } else if (line.startsWith('//', index)) {
      return line.substring(0, index);
    }
  }
  return line;
}

/// The name of the call whose arguments hold [offset] of [code].
String _calleeAt(String code, int offset) {
  var depth = 0;
  for (var index = offset - 1; index >= 0; index--) {
    if (')]}'.contains(code[index])) depth++;
    if ('([{'.contains(code[index]) && depth-- == 0) {
      return code.substring(0, index);
    }
  }
  return '';
}

/// Whether [argument] holds a number other than zero that is not a factor.
bool _hasMeasure(String argument) => _number
    .allMatches(argument.replaceAll(_factor, ''))
    .any((number) => double.parse(number[0]!) != 0);

/// One line per duration, curve, color, spacing, radius or text size that
/// [sources] write as a literal instead of taking it from the tokens
/// (AC-M4, G-U4, G-U7).
///
/// Comments do not count, the token files and the previews may write them,
/// a zero is not a measure, a number that multiplies or divides is a share,
/// and the height of a text style is the one of its lines.
List<String> literalValues(Iterable<Source> sources) {
  final found = <String>[];
  for (final source in sources) {
    if (source.path.contains(_tokens) || source.path.contains(_previews)) {
      continue;
    }
    final code = source.content
        .split('\n')
        .map((line) => _lineToSkip.hasMatch(line) ? '' : _withoutComment(line))
        .join('\n');
    String at(int offset) {
      final line = '\n'.allMatches(code.substring(0, offset)).length + 1;
      return '${source.path}:$line';
    }

    final lines = <(int, String)>[
      for (final MapEntry(key: pattern, value: what) in _literals.entries)
        for (final match in pattern.allMatches(code))
          (match.start, '${at(match.start)} has $what: ${match[0]}'),
      for (final match in _measured.allMatches(code))
        if (!(match[0] == 'height:' &&
                _textStyle.hasMatch(_calleeAt(code, match.start))) &&
            _hasMeasure(
              _argumentAt(code, match.end, call: match[0]!.endsWith('(')),
            ))
          (match.start, '${at(match.start)} has a measure: ${match[0]}'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    found.addAll(lines.map((line) => line.$2));
  }
  return found;
}

void main() {
  group('literals', () {
    test('AC-M4 G-U4 G-U7 detects every kind of literal that has to be a '
        'token', () {
      const path = 'lib/src/widgets/a.dart';
      final sources = [
        (
          path: path,
          content:
              'const a = Duration(milliseconds: 250);\n'
              'final b = Curves.easeInOut;\n'
              'const c = Color(0xFF141A15);\n'
              'final d = EdgeInsets.fromLTRB(15, 13, 15, AppSpacing.s12);\n'
              'final e = EdgeInsets.only(\n'
              '  top: compact ? 5 : AppSpacing.s12,\n'
              ');\n'
              'final f = Radius.circular(8);\n'
              'final g = BorderRadius.circular(4.5);\n'
              'final h = style.copyWith(fontSize: compact ? 9 : 12);\n'
              'final i = style.copyWith(fontSize: (h * 0.09).clamp(30, 64));\n'
              'final j = SizedBox(width: 12);\n'
              'final k = Skeleton(width: 104, height: 38);\n'
              'const l = SizedBox.square(dimension: 10);\n'
              'final m = BoxConstraints(minHeight: compact ? 250 : 340);\n'
              'final n = Curves.easeIn; // Not Curves.linear.\n'
              "final o = Uri.parse('http://a'); const p = Duration(seconds: 1);\n"
              'final q = Border.all(width: 1.5);\n'
              'const r = Size(120, 36);\n',
        ),
      ];

      expect(
        literalValues(sources),
        equals([
          '$path:1 has a duration: Duration(',
          '$path:2 has a curve: Curves.easeInOut',
          '$path:3 has a color: Color(',
          '$path:4 has a measure: EdgeInsets.fromLTRB(',
          '$path:5 has a measure: EdgeInsets.only(',
          '$path:8 has a measure: Radius.circular(',
          '$path:9 has a measure: BorderRadius.circular(',
          '$path:10 has a measure: fontSize:',
          '$path:11 has a measure: fontSize:',
          '$path:12 has a measure: width:',
          '$path:13 has a measure: width:',
          '$path:13 has a measure: height:',
          '$path:14 has a measure: dimension:',
          '$path:15 has a measure: minHeight:',
          '$path:16 has a curve: Curves.easeIn',
          '$path:17 has a duration: Duration(',
          '$path:18 has a measure: width:',
          '$path:19 has a measure: Size(',
        ]),
      );
    });

    test('AC-M4 G-U4 G-U7 leaves out tokens, zeros, shares, line heights, '
        'comments, also at the end of a line, and previews', () {
      final sources = [
        (
          path: 'lib/src/widgets/a.dart',
          content:
              'final a = motion.base + AppMotion.shake;\n'
              'final b = AppCurves.enter;\n'
              'final c = colors.ink.withValues(alpha: 0);\n'
              'final d = EdgeInsets.only(bottom: compact ? 0 : spacing);\n'
              'final e = EdgeInsets.symmetric(horizontal: size.width * 0.05);\n'
              'final f = EdgeInsets.zero;\n'
              'final g = style.copyWith(fontSize: size / 2);\n'
              'final h = BorderRadius.circular(AppRadius.full);\n'
              '/// Not `Duration(seconds: 1)`, `Curves.linear` or '
              '`EdgeInsets.all(8)`.\n'
              '// Nor Color(0xFF000000).\n'
              'final i = motion.base; // Not Curves.linear nor Color(0x1).\n'
              'const j = SizedBox.shrink();\n'
              'final k = SizedBox(width: 0, height: AppSpacing.s4);\n'
              'final l = SizedBox(height: size.height * 0.5);\n'
              'final m = style.copyWith(height: 0.9, letterSpacing: 0);\n'
              'const n = TextStyle(height: 1.4);\n'
              'const o = Size(double.infinity, AppSizes.rule);\n',
        ),
        (
          path: 'lib/src/previews/a_preview.dart',
          content:
              'final a = EdgeInsets.all(16);\n'
              'final b = SizedBox(width: 390);\n'
              'const c = Color(0xFF00FF00);\n',
        ),
        (
          path: 'lib/src/tokens/app_motion.dart',
          content:
              'const fast = Duration(milliseconds: 100);\n'
              'const pop = Curves.easeOutBack;\n',
        ),
      ];

      expect(literalValues(sources), isEmpty);
    });

    test('AC-M4 G-U4 G-U7 no component writes a duration, a curve, a color, '
        'a spacing, a radius, a text size, a width or a height: they come '
        'from the tokens', () {
      final sources = _sourcesOf('lib');

      expect(
        sources.where((source) => source.path.contains(_tokens)),
        hasLength(greaterThan(5)),
      );
      expect(literalValues(sources), isEmpty);
    });
  });
}
