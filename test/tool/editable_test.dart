import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tool/editable.sh', () {
    ProcessResult editable(String path) =>
        Process.runSync('tool/editable.sh', [path]);

    for (final (path, command) in [
      ('lib/app/routes.g.dart', 'dart run build_runner build --workspace'),
      (
        '/repo/packages/pokedex_data/lib/src/database.steps.dart',
        'dart run drift_dev make-migrations',
      ),
      ('lib/l10n/gen/app_localizations_es.dart', 'flutter gen-l10n'),
      (
        '/repo/packages/app_ui/test/src/goldens/ci/app_theme.png',
        'flutter test --update-goldens --tags golden',
      ),
      ('docs/traceability.md', 'dart run tool/traceability.dart'),
      (
        '/repo/packages/pokedex_data/drift_schemas/pokedex/drift_schema_v1.json',
        'dart run drift_dev make-migrations',
      ),
      (
        'packages/pokedex_data/test/drift/pokedex/generated/schema_v1.dart',
        'dart run drift_dev schema generate --data-classes --companions '
            'drift_schemas/pokedex test/drift/pokedex/generated',
      ),
      (
        '/repo/packages/pokedex_data/test/drift/pokedex/generated/schema.dart',
        'dart run drift_dev schema generate',
      ),
    ]) {
      test('AC-H3 refuses $path and names the command that writes it', () {
        final result = editable(path);

        expect(result.exitCode, equals(1));
        expect(result.stderr, contains('$path is not edited by hand'));
        expect(result.stderr, contains(command));
      });
    }

    for (final path in [
      'lib/app/ROUTES.G.DART',
      'docs/Traceability.md',
      'lib/l10n/./gen/app_localizations.dart',
      'lib/l10n//gen/app_localizations.dart',
      'lib/l10n/arb/../gen/app_localizations.dart',
      'lib/l10n/missing/../gen/new_file.dart',
      'packages/app_ui/test/src/Goldens/ci/app_theme.PNG',
    ]) {
      test('AC-H3 refuses $path, another spelling of a generated file', () {
        final result = editable(path);

        expect(result.exitCode, equals(1));
        expect(result.stderr, contains('$path is not edited by hand'));
      });
    }

    group('with symbolic links', () {
      late Directory temp;

      setUp(() {
        temp = Directory.systemTemp.createTempSync('editable_test');
        addTearDown(() => temp.deleteSync(recursive: true));
        File('${temp.path}/real/lib/l10n/gen/app_localizations.dart')
            .createSync(recursive: true);
      });

      test('AC-H3 refuses a link to a generated file', () {
        final link = Link('${temp.path}/alias.dart')
          ..createSync('real/lib/l10n/gen/app_localizations.dart');

        expect(editable(link.path).exitCode, equals(1));
      });

      test('AC-H3 refuses a file under a link to a generated directory', () {
        Link('${temp.path}/shortcut').createSync('real/lib/l10n/gen');

        expect(editable('${temp.path}/shortcut/new.dart').exitCode, equals(1));
      });

      test('AC-H3 accepts a link to a file that is written by hand', () {
        File('${temp.path}/real/lib/main.dart').createSync();
        final link = Link('${temp.path}/alias.dart')
          ..createSync('real/lib/main.dart');

        expect(editable(link.path).exitCode, equals(0));
      });
    });

    for (final path in [
      'lib/app/routes.dart',
      'lib/l10n/arb/app_es.arb',
      'lib/l10n/l10n.dart',
      '/repo/packages/app_ui/test/src/app_theme_golden_test.dart',
      'docs/manual-checklist.md',
      'test/goldens_test.dart',
      'packages/pokedex_data/test/drift/pokedex/migration_test.dart',
      'packages/pokedex_data/build.yaml',
      'packages/pokedex_data/test/fixtures/pokemon_1.json',
    ]) {
      test('AC-H3 accepts $path, which is written by hand', () {
        final result = editable(path);

        expect(result.exitCode, equals(0));
        expect(result.stderr, isEmpty);
      });
    }
  });
}
