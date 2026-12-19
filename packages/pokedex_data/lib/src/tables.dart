import 'package:drift/drift.dart';
import 'package:pokedex_data/src/epoch_milliseconds.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The pages of the listing that are saved (decision 0003).
@DataClassName('SavedPage')
class PokedexPages extends Table {
  /// The position of the first entry of the page, which is its offset in
  /// PokéAPI: 0, 20, 40 and so on.
  IntColumn get firstPosition => integer()();

  /// When the page was saved, which decides whether it is fresh or stale.
  ///
  /// A refresh moves it back to the beginning of time, which makes the page
  /// stale whatever its age.
  IntColumn get savedAt => integer().map(const EpochMilliseconds())();

  /// Whether PokéAPI has a page after this one.
  BoolColumn get hasNext => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {firstPosition};
}

/// How many Pokémon PokéAPI has in all, in the only row of the table.
///
/// Every page brings the total. It is written here with each page, so the
/// one that is read is always the one of the last page that was written.
@DataClassName('SavedTotal')
class PokedexTotal extends Table {
  /// The key of the only row, which is always 0.
  IntColumn get id => integer()();

  /// The total that the last page written brought.
  IntColumn get totalCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The entries of the listing, in the order of PokéAPI.
@DataClassName('SavedEntry')
class PokedexEntries extends Table {
  /// The position in the listing of PokéAPI, from 0.
  IntColumn get position => integer()();

  /// The id of the Pokémon, which is not its position.
  IntColumn get pokemonId => integer()();

  /// The name as PokéAPI gives it.
  TextColumn get name => text()();

  @override
  Set<Column<Object>> get primaryKey => {position};
}

/// The details that were opened, with only the fields in use (AC-O9).
@DataClassName('SavedDetail')
class PokemonDetails extends Table {
  /// The id of the Pokémon.
  IntColumn get id => integer()();

  /// The name as PokéAPI gives it.
  TextColumn get name => text()();

  /// The address of the official artwork, when PokéAPI has one.
  TextColumn get artworkUrl => text().nullable()();

  /// The first type, which is also the mark of an opened row of the listing.
  TextColumn get primaryType => textEnum<PokemonType>()();

  /// The second type, when the Pokémon has two.
  TextColumn get secondaryType => textEnum<PokemonType>().nullable()();

  /// The height in meters.
  RealColumn get heightMeters => real()();

  /// The weight in kilograms.
  RealColumn get weightKilograms => real()();

  /// The names of the abilities, as a JSON list.
  TextColumn get abilities => text()();

  /// The names of the abilities that are hidden, as a JSON list (AC-D8).
  ///
  /// The version 1 of the schema did not keep them: its details migrate with
  /// the list empty, and stale.
  TextColumn get hiddenAbilities => text().withDefault(const Constant('[]'))();

  /// The base stat `hp`.
  IntColumn get hp => integer()();

  /// The base stat `attack`.
  IntColumn get attack => integer()();

  /// The base stat `defense`.
  IntColumn get defense => integer()();

  /// The base stat `special-attack`.
  IntColumn get specialAttack => integer()();

  /// The base stat `special-defense`.
  IntColumn get specialDefense => integer()();

  /// The base stat `speed`.
  IntColumn get speed => integer()();

  /// When the detail was saved, which decides whether it is fresh or stale.
  IntColumn get savedAt => integer().map(const EpochMilliseconds())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The images that were shown, as the files that the server sent (decision
/// 0004).
@DataClassName('SavedImage')
class Images extends Table {
  /// The address of the image, which names its content.
  TextColumn get url => text()();

  /// The file.
  BlobColumn get bytes => blob()();

  /// When the image was downloaded.
  IntColumn get savedAt => integer().map(const EpochMilliseconds())();

  /// When the image was last returned. The ones returned longest ago leave
  /// first when the store is full (AC-O12).
  IntColumn get lastUsedAt => integer().map(const EpochMilliseconds())();

  @override
  Set<Column<Object>> get primaryKey => {url};
}

/// The images that the server said it does not have (AC-L13).
@DataClassName('MissingImage')
class MissingImages extends Table {
  /// The address where there is no image.
  TextColumn get url => text()();

  /// When the server last said so. It is asked again 24 hours later.
  IntColumn get missingSince => integer().map(const EpochMilliseconds())();

  @override
  Set<Column<Object>> get primaryKey => {url};
}
