import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:pokedex_data/pokedex_data.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';

/// The version 1 of the schema is out in the live demo, so a visitor may
/// have a database of it with pages, details and images saved: the
/// version 2 keeps them (decision 0003).
void main() {
  group('a database of the version 1 of $PokedexDatabase', () {
    final savedAt = DateTime(2026, 12, 18, 12);
    final sprite = Uint8List.fromList([1, 2, 3]);
    late SchemaVerifier verifier;
    late InitializedSchema saved;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
      saved = await verifier.schemaAt(1);
      final at = savedAt.millisecondsSinceEpoch;
      saved.rawDatabase
        ..execute('INSERT INTO pokedex_pages VALUES (0, $at, 1)')
        ..execute('INSERT INTO pokedex_total VALUES (0, 1351)')
        ..execute("INSERT INTO pokedex_entries VALUES (0, 6, 'charizard')")
        ..execute(
          'INSERT INTO pokemon_details VALUES (6, ?, NULL, ?, ?, 1.7, 90.5, '
          '?, 78, 84, 78, 109, 85, 100, $at)',
          ['charizard', 'fire', 'flying', '["blaze","solar-power"]'],
        )
        ..execute('INSERT INTO images VALUES (?, ?, $at, $at)', [
          '${spriteUrlOf(6)}',
          sprite,
        ]);
    });

    /// Opens the saved database with the code of today.
    Future<PokedexDatabase> migrated() async {
      final database = PokedexDatabase(saved.newConnection());
      addTearDown(database.close);
      await verifier.migrateAndValidate(
        database,
        GeneratedHelper.versions.last,
      );
      return database;
    }

    test('AC-O7 keeps its pages, its entries and the marks of the opened '
        'rows', () async {
      final database = await migrated();

      expect(
        await database.watchListing().first,
        equals(
          PokedexListing(
            entries: [
              PokedexEntry(
                id: 6,
                name: 'charizard',
                spriteUrl: spriteUrlOf(6),
                types: const [PokemonType.fire, PokemonType.flying],
              ),
            ],
            hasNextPage: true,
            totalCount: 1351,
            openedCount: 1,
          ),
        ),
      );
      expect(await database.pageSavedAt(0), equals(savedAt));
    });

    test(
      'AC-O7 keeps its details, with no ability known to be hidden',
      () async {
        final database = await migrated();

        expect(
          await database.watchDetail(6).first,
          equals(
            PokemonDetail(
              id: 6,
              name: 'charizard',
              spriteUrl: spriteUrlOf(6),
              artworkUrl: null,
              types: const [PokemonType.fire, PokemonType.flying],
              heightMeters: 1.7,
              weightKilograms: 90.5,
              abilities: const [
                PokemonAbility(name: 'blaze', isHidden: false),
                PokemonAbility(name: 'solar-power', isHidden: false),
              ],
              stats: const PokemonStats(
                hp: 78,
                attack: 84,
                defense: 78,
                specialAttack: 109,
                specialDefense: 85,
                speed: 100,
              ),
            ),
          ),
        );
      },
    );

    test('AC-O6 makes its details stale, so that the next time one shows '
        'it is asked again and learns which ability is hidden', () async {
      final database = await migrated();

      expect(
        await database.detailSavedAt(6),
        equals(DateTime.fromMillisecondsSinceEpoch(0)),
      );
    });

    test('AC-O7 keeps its images', () async {
      final database = await migrated();

      expect(
        await database.useImage(spriteUrlOf(6), at: savedAt),
        equals(sprite),
      );
    });

    test('AC-O7 left halfway by a migration that stopped, is as the version '
        '1 left it, and the next opening migrates it with its data', () async {
      // The step stops after it adds the column, as it would if the app
      // were closed there.
      saved.rawDatabase.execute(
        'CREATE TRIGGER stop BEFORE UPDATE ON pokemon_details '
        "BEGIN SELECT RAISE(ABORT, 'stopped'); END",
      );
      final interrupted = PokedexDatabase(saved.newConnection());
      await expectLater(
        interrupted.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      await interrupted.close();
      saved.rawDatabase.execute('DROP TRIGGER stop');
      final columns = saved.rawDatabase.select(
        'SELECT name FROM pragma_table_info(?)',
        ['pokemon_details'],
      );

      expect(saved.rawDatabase.userVersion, equals(1));
      expect([
        for (final column in columns) column['name'],
      ], isNot(contains('hidden_abilities')));
      final database = await migrated();
      expect((await database.watchDetail(6).first)?.name, equals('charizard'));
      expect(
        await database.useImage(spriteUrlOf(6), at: savedAt),
        equals(sprite),
      );
    });

    test(
      'AC-O7 that already has the column of the version 2 and is still '
      'marked as the version 1 opens as the version 2 with its data',
      () async {
        saved.rawDatabase.execute(
          'ALTER TABLE pokemon_details '
          "ADD COLUMN hidden_abilities TEXT NOT NULL DEFAULT '[]'",
        );

        final database = await migrated();

        expect(
          (await database.watchDetail(6).first)?.name,
          equals('charizard'),
        );
        expect(
          await database.detailSavedAt(6),
          equals(DateTime.fromMillisecondsSinceEpoch(0)),
        );
      },
    );
  });
}
