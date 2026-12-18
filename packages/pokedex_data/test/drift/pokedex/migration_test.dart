import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';

void main() {
  group('the schema of $PokedexDatabase', () {
    late SchemaVerifier verifier;

    setUp(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
    });

    const versions = GeneratedHelper.versions;

    test('G-D4 is in code the one that was exported last, under the same '
        'version', () async {
      final database = PokedexDatabase(NativeDatabase.memory());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, versions.last);
      expect(database.schemaVersion, equals(versions.last));
    });

    // Every exported version before the last one gets its test here. The
    // first version has none before it, so these start with the second.
    for (final version in versions.take(versions.length - 1)) {
      test('AC-O7 opens a database of the version $version with the schema '
          'of the last version', () async {
        final database = PokedexDatabase(await verifier.startAt(version));
        addTearDown(database.close);

        await verifier.migrateAndValidate(database, versions.last);
      });
    }

    test('AC-O7 opens a database of an unknown version with the schema of '
        'the last version, and with nothing saved', () async {
      final saved = await verifier.schemaAt(versions.last);
      saved.rawDatabase
        ..execute('DROP TABLE pokemon_details')
        ..execute('CREATE TABLE pokemon_details (id INTEGER, moves TEXT)')
        ..execute("INSERT INTO pokemon_details VALUES (25, 'thunder')")
        ..execute('CREATE TABLE of_another_version (id INTEGER)')
        ..execute('PRAGMA user_version = ${versions.last + 98}');
      final database = PokedexDatabase(saved.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(
        database,
        versions.last,
        options: const ValidationOptions(validateDropped: true),
      );

      expect(await database.watchDetail(25).first, isNull);
    });
  });
}
