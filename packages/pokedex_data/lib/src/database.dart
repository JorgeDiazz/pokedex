import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pokedex_data/src/database.steps.dart';
import 'package:pokedex_data/src/epoch_milliseconds.dart';
import 'package:pokedex_data/src/mappers.dart';
import 'package:pokedex_data/src/tables.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

part 'database.g.dart';

/// The local database: the only source of what the screens show (G-D7).
///
/// It holds a copy of what PokéAPI answered, and nothing else. It does not
/// know where its file is: the app gives it the connection of each platform
/// and the tests one in memory.
@DriftDatabase(
  tables: [
    PokedexPages,
    PokedexTotal,
    PokedexEntries,
    PokemonDetails,
    Images,
    MissingImages,
  ],
)
class PokedexDatabase extends _$PokedexDatabase {
  /// Opens the database over the connection that it is given.
  new(super.e);

  /// The date of a page that a refresh marked as stale.
  static final _longAgo = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  int get schemaVersion => 2;

  /// The oldest version whose database keeps what it saved when it
  /// migrates. The version 1 is out in the live demo (decision 0003).
  static const _keptFrom = 1;

  /// A database from [_keptFrom] on migrates step by step and keeps what it
  /// saved. Everything saved is a copy of PokéAPI, so an older database, or
  /// one of an unknown version, is emptied: the cache is lost, never the
  /// start of the app (AC-O7).
  ///
  /// The whole migration, with the version that each step writes, is one
  /// transaction: one that stops halfway leaves the database as it was,
  /// and the next opening runs it again.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) => transaction(() async {
      if (from < _keptFrom || from > to) {
        await _recreate(migrator);
      } else {
        await stepByStep(
          from1To2: (migrator, schema) async {
            // Safe to run twice: a database that already got the column by
            // any path keeps it.
            final columns = await customSelect(
              "SELECT name FROM pragma_table_info('pokemon_details')",
            ).map((column) => column.read<String>('name')).get();
            if (!columns.contains('hidden_abilities')) {
              await migrator.addColumn(
                schema.pokemonDetails,
                schema.pokemonDetails.hiddenAbilities,
              );
            }
            // The version 1 did not keep which abilities are hidden: a
            // stale detail shows at once and is asked again (AC-O6).
            await customStatement('UPDATE pokemon_details SET saved_at = 0');
          },
        )(migrator, from, to);
      }
    }),
  );

  Future<void> _recreate(Migrator migrator) async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%'",
    ).get();
    for (final table in tables) {
      await migrator.deleteTable(table.read('name'));
    }
    await migrator.createAll();
  }

  /// The saved listing, now and after every change to what it shows.
  ///
  /// The query that is watched reads nothing: it only says when one of the
  /// four tables changed. Each listing is then read in one transaction, so
  /// a page that is replaced is never seen half replaced.
  Stream<PokedexListing> watchListing() => customSelect(
    'SELECT 1',
    readsFrom: {pokedexPages, pokedexTotal, pokedexEntries, pokemonDetails},
  ).watch().asyncMap((_) => transaction(_readListing));

  Future<PokedexListing> _readListing() async {
    final entries = await (select(pokedexEntries).join([
      leftOuterJoin(
        pokemonDetails,
        pokemonDetails.id.equalsExp(pokedexEntries.pokemonId),
      ),
    ])..orderBy([OrderingTerm.asc(pokedexEntries.position)])).get();
    final lastPage =
        await (select(pokedexPages)
              ..orderBy([(page) => OrderingTerm.desc(page.firstPosition)])
              ..limit(1))
            .getSingleOrNull();
    final total = await select(pokedexTotal).getSingleOrNull();
    return PokedexListing(
      entries: [
        for (final row in entries)
          _entryOf(
            row.readTable(pokedexEntries),
            row.readTableOrNull(pokemonDetails),
          ),
      ],
      hasNextPage: lastPage?.hasNext ?? true,
      totalCount: total?.totalCount,
      openedCount: await pokemonDetails.count().getSingle(),
    );
  }

  static PokedexEntry _entryOf(SavedEntry entry, SavedDetail? detail) =>
      PokedexEntry(
        id: entry.pokemonId,
        name: entry.name,
        spriteUrl: spriteUrlOf(entry.pokemonId),
        types: [?detail?.primaryType, ?detail?.secondaryType],
      );

  /// When the page number [page] was saved, or `null` when it is not.
  Future<DateTime?> pageSavedAt(int page) =>
      (select(pokedexPages)..where(
            (saved) => saved.firstPosition.equals(page * pokedexPageSize),
          ))
          .map((saved) => saved.savedAt)
          .getSingleOrNull();

  /// Replaces the page number [page] with [entries], in one change.
  ///
  /// Only the entries of that page are replaced. When the page has no page
  /// after it, the entries and the pages saved after it are deleted.
  ///
  /// [markOtherPagesStale] also marks every other saved page as stale, which
  /// is what a refresh does (AC-L14).
  Future<void> savePage({
    required int page,
    required List<PokedexEntry> entries,
    required bool hasNextPage,
    required int totalCount,
    required DateTime savedAt,
    bool markOtherPagesStale = false,
  }) {
    final first = page * pokedexPageSize;
    return transaction(() async {
      await (delete(pokedexEntries)..where(
            (entry) => hasNextPage
                ? entry.position.isBetweenValues(
                    first,
                    first + pokedexPageSize - 1,
                  )
                : entry.position.isBiggerOrEqualValue(first),
          ))
          .go();
      if (!hasNextPage) {
        await (delete(
          pokedexPages,
        )..where((saved) => saved.firstPosition.isBiggerThanValue(first))).go();
      }
      if (markOtherPagesStale) {
        await update(pokedexPages)
            .write(PokedexPagesCompanion(savedAt: Value(_longAgo)));
      }
      await batch(
        (batch) => batch.insertAll(pokedexEntries, [
          for (final (index, entry) in entries.indexed)
            PokedexEntriesCompanion.insert(
              position: Value(first + index),
              pokemonId: entry.id,
              name: entry.name,
            ),
        ]),
      );
      await into(pokedexPages).insertOnConflictUpdate(
        PokedexPagesCompanion.insert(
          firstPosition: Value(first),
          savedAt: savedAt,
          hasNext: hasNextPage,
        ),
      );
      await into(pokedexTotal).insertOnConflictUpdate(
        PokedexTotalCompanion.insert(
          id: const Value(0),
          totalCount: totalCount,
        ),
      );
    });
  }

  /// The saved detail of the Pokémon [id], or `null` when there is none, now
  /// and after every change.
  Stream<PokemonDetail?> watchDetail(int id) =>
      (select(pokemonDetails)..where((saved) => saved.id.equals(id)))
          .map(
            (saved) => PokemonDetail(
              id: saved.id,
              name: saved.name,
              spriteUrl: spriteUrlOf(saved.id),
              artworkUrl: switch (saved.artworkUrl) {
                final url? => Uri.parse(url),
                null => null,
              },
              types: [saved.primaryType, ?saved.secondaryType],
              heightMeters: saved.heightMeters,
              weightKilograms: saved.weightKilograms,
              abilities: _abilitiesOf(saved),
              stats: PokemonStats(
                hp: saved.hp,
                attack: saved.attack,
                defense: saved.defense,
                specialAttack: saved.specialAttack,
                specialDefense: saved.specialDefense,
                speed: saved.speed,
              ),
            ),
          )
          .watchSingleOrNull();

  static List<PokemonAbility> _abilitiesOf(SavedDetail saved) {
    final hidden = (jsonDecode(saved.hiddenAbilities) as List).toSet();
    return [
      for (final name in (jsonDecode(saved.abilities) as List).cast<String>())
        PokemonAbility(name: name, isHidden: hidden.contains(name)),
    ];
  }

  /// When the detail of the Pokémon [id] was saved, or `null` when it is
  /// not.
  Future<DateTime?> detailSavedAt(int id) =>
      (select(pokemonDetails)..where((saved) => saved.id.equals(id)))
          .map((saved) => saved.savedAt)
          .getSingleOrNull();

  /// Saves [detail], in place of the one that was saved for that Pokémon.
  Future<void> saveDetail(PokemonDetail detail, {required DateTime savedAt}) =>
      into(pokemonDetails).insertOnConflictUpdate(
        PokemonDetailsCompanion.insert(
          id: Value(detail.id),
          name: detail.name,
          artworkUrl: Value(detail.artworkUrl?.toString()),
          primaryType: detail.types.first,
          secondaryType: Value(detail.types.elementAtOrNull(1)),
          heightMeters: detail.heightMeters,
          weightKilograms: detail.weightKilograms,
          abilities: jsonEncode([
            for (final ability in detail.abilities) ability.name,
          ]),
          hiddenAbilities: Value(
            jsonEncode([
              for (final ability in detail.abilities)
                if (ability.isHidden) ability.name,
            ]),
          ),
          hp: detail.stats.hp,
          attack: detail.stats.attack,
          defense: detail.stats.defense,
          specialAttack: detail.stats.specialAttack,
          specialDefense: detail.stats.specialDefense,
          speed: detail.stats.speed,
          savedAt: savedAt,
        ),
      );

  /// The bytes of the saved image at [url], or `null` when it is not saved.
  ///
  /// Reading an image is using it: [at] becomes its last use.
  Future<Uint8List?> useImage(Uri url, {required DateTime at}) async {
    final used =
        await (update(images)..where((image) => image.url.equals('$url')))
            .writeReturning(ImagesCompanion(lastUsedAt: Value(at)));
    return used.singleOrNull?.bytes;
  }

  /// Saves the image at [url], used for the first time [at].
  ///
  /// If the saved images then weigh more than [byteLimit], the ones used
  /// longest ago are deleted until they fit (AC-O12).
  Future<void> saveImage(
    Uri url,
    Uint8List bytes, {
    required DateTime at,
    required int byteLimit,
  }) => transaction(() async {
    await into(images).insertOnConflictUpdate(
      ImagesCompanion.insert(
        url: '$url',
        bytes: bytes,
        savedAt: at,
        lastUsedAt: at,
      ),
    );
    // ponytail: weighs every saved image on each save. PokéAPI has some 2,700
    // images in all; keep a running total if that ever grows.
    final size = images.bytes.length;
    final saved =
        await (selectOnly(images)
              ..addColumns([images.url, size])
              ..orderBy([
                OrderingTerm.asc(images.lastUsedAt),
                OrderingTerm.asc(images.rowId),
              ]))
            .get();
    var excess =
        saved.fold(0, (total, image) => total + (image.read(size) ?? 0)) -
        byteLimit;
    final leastUsed = <String>[];
    for (final image in saved) {
      if (excess <= 0) break;
      leastUsed.add(image.read(images.url) ?? '');
      excess -= image.read(size) ?? 0;
    }
    await (delete(images)..where((image) => image.url.isIn(leastUsed))).go();
  });

  /// When the server last said that there is no image at [url], or `null`
  /// when it never did.
  Future<DateTime?> imageMissingSince(Uri url) =>
      (select(missingImages)..where((missing) => missing.url.equals('$url')))
          .map((missing) => missing.missingSince)
          .getSingleOrNull();

  /// Remembers that [at] that moment the server had no image at [url].
  Future<void> saveMissingImage(Uri url, {required DateTime at}) =>
      into(missingImages).insertOnConflictUpdate(
        MissingImagesCompanion.insert(url: '$url', missingSince: at),
      );
}
