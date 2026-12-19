import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_imports.dart';
import 'rules.dart';

/// Packages that any file of `lib/` may import.
const _sharedPackages = {
  'app_ui',
  'bloc',
  'equatable',
  'flutter',
  'flutter_bloc',
  'flutter_localizations',
  'intl',
  'material_ui',
  'pokedex_domain',
};

/// Packages that only `lib/app/` may import: the data layer, the platform
/// plugins, the navigation, and the HTTP client and the database that the
/// composition builds for each platform.
const _appOnlyPackages = {
  'connectivity_plus',
  'drift',
  'drift_flutter',
  'fetch_client',
  'flutter_web_plugins',
  'go_router',
  'http',
  'pokedex_data',
  'sqlite3',
};

/// What a Cubit may not import: it only knows `package:bloc` and the domain.
const _flutterImports = [
  'dart:ui',
  'package:flutter/',
  'package:flutter_bloc/',
  'package:material_ui/',
];

/// Everything `pokedex_domain` may import: itself, its two dependencies and
/// the Dart libraries that exist on every platform.
const _domainImports = [
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
  'package:equatable/',
  'package:meta/',
  'package:pokedex_domain/',
];

/// The Material import that is deprecated since Flutter 3.47.
const _deprecatedMaterial = ['package:flutter/material.dart'];

/// What gives direct access to HTTP or to the database.
const _httpAndDatabaseImports = [
  'dart:io',
  'package:drift/',
  'package:drift_flutter/',
  'package:fetch_client/',
  'package:http/',
  'package:sqlite3/',
];

Source _source(String path, String content) => (path: path, content: content);

void main() {
  group('architecture', () {
    final root = Directory.current;
    String pubspecOf(String package) =>
        File('${root.path}/$package/pubspec.yaml').readAsStringSync();

    final lib = sourcesIn(root, ['lib']);
    final outsideApp = lib.where((source) => featureOf(source.path) != 'app');
    final cubits = lib.where(
      (source) => source.path.split('/').contains('cubit'),
    );

    test('G-A1 detects a dependency that is not allowed', () {
      const pubspec = 'dependencies:\n  equatable: ^3.0.0\n  http: ^1.7.0\n';

      expect(
        dependenciesOf(pubspec).difference({'equatable', 'meta'}),
        equals({'http'}),
      );
    });

    test('G-A1 pokedex_domain depends only on equatable and meta', () {
      final dependencies = dependenciesOf(pubspecOf('packages/pokedex_domain'));

      expect(dependencies.difference({'equatable', 'meta'}), isEmpty);
    });

    test('G-A1 detects an import that the domain may not have', () {
      final sources = [
        _source(
          'lib/src/a.dart',
          '// ignore_for_file: depend_on_referenced_packages\n'
              "import 'package:drift/drift.dart';\n"
              "import 'package:http/http.dart' as http;\n"
              "import 'dart:isolate';\n"
              "import 'dart:async';\n"
              "import 'package:equatable/equatable.dart';\n"
              "import 'package:pokedex_domain/src/b.dart';\n"
              "export 'src/c.dart';\n"
              "export '../../../pokedex_data/lib/pokedex_data.dart';\n",
        ),
      ];

      expect(
        importsOutside(sources, _domainImports),
        equals([
          'lib/src/a.dart imports package:drift/drift.dart',
          'lib/src/a.dart imports package:http/http.dart',
          'lib/src/a.dart imports dart:isolate',
          'lib/src/a.dart imports ../../../pokedex_data/lib/pokedex_data.dart',
        ]),
      );
    });

    test('G-A1 detects what a conditional import chooses between', () {
      final sources = [
        _source(
          'lib/src/a.dart',
          "import 'package:pokedex_domain/src/b.dart'\n"
              "    if (dart.library.io) 'dart:io';\n",
        ),
      ];

      expect(
        importsOutside(sources, _domainImports),
        equals(['lib/src/a.dart imports dart:io']),
      );
    });

    test('G-A1 pokedex_domain imports only itself, its dependencies and '
        'pure Dart', () {
      final sources = sourcesIn(root, ['packages/pokedex_domain/lib']);

      expect(sources, isNotEmpty);
      expect(importsOutside(sources, _domainImports), isEmpty);
    });

    test('G-A2 detects the dependencies that need Flutter', () {
      final dependents = flutterDependents([
        'bloc',
        'connectivity_plus',
        'drift_flutter',
        'flutter',
      ], packageRoots(root));

      expect(
        dependents,
        equals(['connectivity_plus', 'drift_flutter', 'flutter']),
      );
    });

    test('G-A2 detects an import of Flutter', () {
      final sources = [
        _source('lib/src/a.dart', "import 'package:flutter/widgets.dart';"),
        _source('lib/src/b.dart', "import 'dart:ui' as ui;"),
        _source('lib/src/c.dart', "import 'dart:async';"),
      ];

      expect(
        forbiddenImports(sources, ['dart:ui', 'package:flutter']),
        equals([
          'lib/src/a.dart imports package:flutter/widgets.dart',
          'lib/src/b.dart imports dart:ui',
        ]),
      );
    });

    test('G-A2 pokedex_data depends on nothing that needs Flutter', () {
      final dependencies = dependenciesOf(pubspecOf('packages/pokedex_data'));

      expect(flutterDependents(dependencies, packageRoots(root)), isEmpty);
    });

    test('G-A2 pokedex_data imports neither Flutter nor dart:ui', () {
      final sources = sourcesIn(root, ['packages/pokedex_data/lib']);

      expect(sources, isNotEmpty);
      expect(
        forbiddenImports(sources, ['dart:ui', 'package:flutter']),
        isEmpty,
      );
    });

    test('G-A2 pokedex_data depends on pokedex_domain, never the reverse', () {
      expect(
        dependenciesOf(pubspecOf('packages/pokedex_data')),
        contains('pokedex_domain'),
      );
      expect(
        dependenciesOf(pubspecOf('packages/pokedex_domain')),
        isNot(contains('pokedex_data')),
      );
    });

    test('G-A3 detects a screen that imports the data layer or a plugin', () {
      final sources = [
        _source(
          'lib/pokedex/view/pokedex_view.dart',
          "import 'package:pokedex_data/pokedex_data.dart';\n"
              "import 'package:connectivity_plus/connectivity_plus.dart';\n"
              "import 'package:pokedex_domain/pokedex_domain.dart';\n",
        ),
      ];

      expect(
        forbiddenImports(sources, importPrefixes(_appOnlyPackages)),
        hasLength(2),
      );
    });

    test('G-A3 every dependency of the app is shared or only for lib/app', () {
      expect(
        dependenciesOf(pubspecOf('.')),
        equals({..._sharedPackages, ..._appOnlyPackages}),
      );
    });

    test('G-A3 only lib/app imports pokedex_data or a platform plugin', () {
      expect(lib, isNotEmpty);
      expect(
        forbiddenImports(outsideApp, importPrefixes(_appOnlyPackages)),
        isEmpty,
      );
    });

    test('G-A4 detects a Cubit that imports Flutter or flutter_bloc', () {
      final sources = [
        _source(
          'lib/pokedex/cubit/pokedex_cubit.dart',
          "import 'package:bloc/bloc.dart';\n"
              "import 'package:flutter_bloc/flutter_bloc.dart';\n"
              "import 'package:flutter/foundation.dart';\n",
        ),
      ];

      expect(forbiddenImports(sources, _flutterImports), hasLength(2));
    });

    test('G-A4 no Cubit imports Flutter or flutter_bloc', () {
      expect(forbiddenImports(cubits, _flutterImports), isEmpty);
    });

    test('G-A5 detects a direct use of HTTP or of the database', () {
      final sources = [
        _source(
          'lib/pokedex/cubit/pokedex_cubit.dart',
          "import 'package:http/http.dart' as http;\n"
              "import 'package:drift/drift.dart';\n"
              "import 'dart:io';\n",
        ),
      ];

      expect(forbiddenImports(sources, _httpAndDatabaseImports), hasLength(3));
    });

    test('G-A5 no widget or Cubit imports an HTTP client or a database', () {
      expect(forbiddenImports(outsideApp, _httpAndDatabaseImports), isEmpty);
    });

    test('G-A8 nothing that the web build reaches imports a library only '
        'for Android and iOS', () {
      expect(nativeImportsOnTheWeb(root), isEmpty);
    });

    test('G-A8 no code chooses its platform outside lib/app', () {
      expect(platformCodeOutsideApp(root), isEmpty);
    });

    test('G-A6 app_ui depends only on Flutter and material_ui', () {
      final dependencies = dependenciesOf(pubspecOf('packages/app_ui'));

      expect(dependencies.difference({'flutter', 'material_ui'}), isEmpty);
    });

    test('G-A7 detects a feature that imports another one or the routes', () {
      const view = 'lib/pokedex/view/pokedex_view.dart';
      final sources = [
        _source(
          view,
          "import 'package:pokedex/app/routes.dart';\n"
          "import 'package:pokedex/pokemon_detail/view/detail_view.dart';\n"
          "import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';\n"
          "import 'package:pokedex/l10n/l10n.dart';\n",
        ),
        _source(
          'lib/app/view/pokedex_page.dart',
          "import 'package:pokedex/pokedex/view/pokedex_view.dart';\n",
        ),
      ];

      expect(
        crossFeatureImports(sources, 'pokedex'),
        equals([
          '$view imports package:pokedex/app/routes.dart',
          '$view imports package:pokedex/pokemon_detail/view/detail_view.dart',
        ]),
      );
    });

    test('G-A7 no feature imports another feature or the routes', () {
      expect(crossFeatureImports(lib, 'pokedex'), isEmpty);
    });

    test('G-U1 detects a text written inside a view', () {
      final sources = [
        _source(
          'lib/pokedex/view/pokedex_view.dart',
          "import 'package:material_ui/material_ui.dart';\n"
              '// A comment that says "hello".\n'
              "final title = Text('Pokédex');\n"
              r"final number = Text('#${id.toString().padLeft(4, '0')}');"
              '\n'
              'final tooltip = Tooltip(message: "Actualizar");\n',
        ),
        _source('lib/pokedex/cubit/pokedex_cubit.dart', "const a = 'text';"),
      ];

      expect(
        hardcodedTexts(sources),
        equals([
          "lib/pokedex/view/pokedex_view.dart:3 has the text 'Pokédex'",
          'lib/pokedex/view/pokedex_view.dart:5 has the text "Actualizar"',
        ]),
      );
    });

    test('G-U1 no view has a text written in it', () {
      final views = lib.where((it) => it.path.split('/').contains('view'));

      expect(views, isNotEmpty);
      expect(hardcodedTexts(views), isEmpty);
    });

    test('G-U3 detects the files that mention the layout breakpoint', () {
      final sources = [
        _source('lib/a.dart', 'const expanded = 840;'),
        _source('lib/b.dart', 'if (width >= 840.0) {}'),
        _source('lib/c.dart', 'const other = 1840; const color = 0xFF840000;'),
      ];

      expect(
        filesMentioning(sources, 840),
        equals(['lib/a.dart', 'lib/b.dart']),
      );
    });

    test('G-U3 the breakpoint 840 is written in one file at most', () {
      final sources = sourcesIn(root, ['lib', 'packages/app_ui/lib']);

      expect(filesMentioning(sources, 840).length, lessThanOrEqualTo(1));
    });

    test('G-U4 detects colors and text sizes written as literals', () {
      final sources = [
        _source(
          'lib/pokedex/view/pokedex_view.dart',
          'final a = Color(0xFFDC0A2D);\n'
              'final b = Color.fromARGB(255, 0, 0, 0);\n'
              'final c = Colors.red;\n'
              'final d = TextStyle(fontSize: 14);\n'
              'final e = Theme.of(context).colorScheme.primary;\n'
              'final f = TextStyle(fontSize: tokens.body);\n'
              '/// A [Color] or `Colors.red` in a comment.\n',
        ),
      ];

      expect(literalStyles(sources), hasLength(4));
    });

    test('G-U4 no color or text size is a literal outside app_ui', () {
      expect(literalStyles(lib), isEmpty);
    });

    test('G-U4 detects spacings and radii written as numbers', () {
      const view = 'lib/pokedex/view/pokedex_view.dart';
      final sources = [
        _source(
          view,
          'final a = EdgeInsets.all(16);\n'
          'final b = EdgeInsets.symmetric(\n'
          '  horizontal: AppSpacing.md,\n'
          '  vertical: 8,\n'
          ');\n'
          'final c = BorderRadius.circular(12);\n'
          'final d = BorderRadius.all(Radius.circular(4.5));\n'
          'final e = EdgeInsets.all(AppSpacing.s16);\n'
          'final f = BorderRadius.circular(AppRadius.md);\n'
          'final g = EdgeInsets.zero;\n'
          '/// Use `EdgeInsets.all(8)`, said a comment.\n'
          'final h = EdgeInsetsDirectional.only(start: 4);\n'
          'final i = Radius.elliptical(tokens.radius, 2);\n',
        ),
      ];

      expect(
        literalSpacings(sources),
        equals([
          '$view:1 has a spacing or a radius written as a number',
          '$view:2 has a spacing or a radius written as a number',
          '$view:6 has a spacing or a radius written as a number',
          '$view:7 has a spacing or a radius written as a number',
          '$view:12 has a spacing or a radius written as a number',
          '$view:13 has a spacing or a radius written as a number',
        ]),
      );
    });

    test('G-U4 no spacing or radius is a number outside app_ui', () {
      expect(literalSpacings(lib), isEmpty);
    });

    test('G-U4 G-U7 detects the measures, durations and curves that a view '
        'writes', () {
      const view = 'lib/pokedex/view/pokedex_view.dart';
      final sources = [
        _source(
          view,
          'const a = Duration(milliseconds: 250);\n'
          'final b = Curves.easeOut;\n'
          'const c = Size(104, 38);\n'
          'final d = BoxConstraints(maxWidth: 600);\n'
          'final e = SizedBox(height: compact ? 36 : AppSpacing.s48);\n'
          'static const _share = 0.45;\n'
          'const double _width = 600;\n'
          'final f = SizedBox(width: size.width * 0.5, height: 0);\n'
          'final g = Size.square(AppSizes.touchTarget);\n'
          '/// A comment with `Size(1, 2)`.\n'
          'const h = [0, 1, 2];\n',
        ),
        _source('lib/pokedex/previews/a_preview.dart', 'const a = 390.0;\n'),
        _source('packages/app_ui/lib/src/widgets/a.dart', 'const a = 4.0;\n'),
      ];

      expect(
        literalMeasures(sources),
        equals([
          '$view:1 has a duration',
          '$view:2 has a curve',
          '$view:3 has a measure',
          '$view:4 has a measure',
          '$view:5 has a measure',
          '$view:6 has a numeric constant',
          '$view:7 has a numeric constant',
        ]),
      );
    });

    test('G-U4 G-U7 no view writes a measure, a duration or a curve', () {
      expect(literalMeasures(lib), isEmpty);
    });

    test('G-U5 detects the deprecated Material import', () {
      final sources = [
        _source('lib/a.dart', "import 'package:flutter/material.dart';"),
        _source('lib/b.dart', "import 'package:material_ui/material_ui.dart';"),
      ];

      expect(forbiddenImports(sources, _deprecatedMaterial), hasLength(1));
    });

    test('G-U5 Material is imported from package:material_ui', () {
      final sources = sourcesIn(root, ['lib', 'test', 'packages']);

      expect(sources, isNotEmpty);
      expect(forbiddenImports(sources, _deprecatedMaterial), isEmpty);
    });
  });
}
