import 'package:equatable/equatable.dart';
import 'package:pokedex_domain/src/pokedex_entry.dart';

/// How many entries a page of the listing has (AC-L1). Only the last page
/// of the list can have fewer.
///
/// Page `n`, counting from 0, is the response to
/// `GET /pokemon?limit=20&offset=20n`.
const pokedexPageSize = 20;

/// The listing as the local database holds it at one moment.
///
/// It is what `PokemonRepository.watchPokedex` emits. It describes
/// everything that is saved, from this session or from an earlier one,
/// fresh or stale. A session shows only the pages it asked for, and this
/// class is the one place that says which entries those are
/// ([firstPages]), whether they reach the end of the list ([endsWithin])
/// and whether there is nothing to list ([isKnownEmpty]).
final class PokedexListing extends Equatable {
  /// Creates the listing that the database holds.
  const new({
    required this.entries,
    required this.hasNextPage,
    required this.totalCount,
    required this.openedCount,
  });

  /// The saved entries in the order of PokéAPI, starting at its first
  /// result. It is empty when no page is saved, or when the first page is
  /// saved and PokéAPI has no results.
  ///
  /// Pages are ensured in order, so the list has no gaps: page `n` is the
  /// entries from position `n * pokedexPageSize` on.
  final List<PokedexEntry> entries;

  /// Whether PokéAPI has more results after the last of [entries].
  ///
  /// It is `false` only when the last saved page says that no page follows
  /// it. It is `true` in every other case, also when no page is saved.
  final bool hasNextPage;

  /// How many Pokémon PokéAPI has in all, which is the `count` of the page
  /// that was written last, or `null` while no page is saved.
  ///
  /// It is the total that the opened count is read against (AC-L15).
  final int? totalCount;

  /// How many Pokémon have their detail saved, which is how many were
  /// opened (AC-L15).
  ///
  /// It counts every saved detail, also that of a Pokémon whose entry is
  /// not in [entries] because it was opened from its URL.
  final int openedCount;

  /// Whether the Pokédex is known to have nothing to list: the first page
  /// is saved and has no entries (AC-L7).
  ///
  /// It is `false` while no page is saved, when nothing is known yet.
  bool get isKnownEmpty => totalCount != null && entries.isEmpty;

  /// The entries that a session that asked for [pageCount] pages shows:
  /// those of the first [pageCount] pages, as many of them as are saved.
  ///
  /// [pageCount] is how many pages the session ensured, from the first one
  /// and in order, and is not negative. A page that was saved in an earlier
  /// session shows as soon as the session asks for it, and no sooner
  /// (AC-L14).
  List<PokedexEntry> firstPages(int pageCount) =>
      entries.take(pageCount * pokedexPageSize).toList();

  /// Whether a session that asked for [pageCount] pages reached the end of
  /// the list (AC-L11).
  ///
  /// It did when the last saved page has no page after it and the first
  /// [pageCount] pages hold every saved entry. Saved entries beyond them
  /// are pages still to ask for.
  bool endsWithin(int pageCount) =>
      !hasNextPage && entries.length <= pageCount * pokedexPageSize;

  @override
  List<Object?> get props => [entries, hasNextPage, totalCount, openedCount];
}
