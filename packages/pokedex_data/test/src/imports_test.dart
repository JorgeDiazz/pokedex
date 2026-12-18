import 'dart:io';

import 'package:test/test.dart';

/// Everything the library may import: Dart libraries that exist on every
/// platform, its four packages and itself.
const _allowed = [
  'dart:async',
  'dart:convert',
  'dart:typed_data',
  'package:drift/drift.dart',
  'package:drift/internal/versioned_schema.dart',
  'package:http/http.dart',
  'package:json_annotation/json_annotation.dart',
  'package:pokedex_data/',
  'package:pokedex_domain/pokedex_domain.dart',
  'src/',
];

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

void main() {
  group('pokedex_data', () {
    test('G-A2 imports nothing of a platform, native or Web: the app is '
        'the one that gives it its connections', () {
      final imports = {
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            for (final directive in _directive.allMatches(
              file.readAsStringSync(),
            ))
              directive.group(1),
      };

      expect(imports, isNotEmpty);
      expect(
        imports.where((uri) => !_allowed.any(uri.toString().startsWith)),
        isEmpty,
      );
    });
  });
}
