part of 'pokedex_cubit.dart';

/// What the screen of the listing shows as a whole, which the first page
/// decides.
enum PokedexStatus {
  /// The first page is on its way: the screen shows its skeleton (AC-L5).
  loading,

  /// There are entries to show.
  success,

  /// There is nothing to show: either the first page failed for lack of
  /// connection and nothing is saved, and then
  /// [PokedexState.pageFailure] is a [NoConnection], or PokéAPI has no
  /// results, and then it is `null` (AC-L7).
  empty,

  /// The first page failed for another reason and nothing is saved:
  /// [PokedexState.pageFailure] says why (AC-L6).
  failure,
}

/// The listing as its screen shows it (decision 0005).
///
/// It is a single class because the entries that are already shown have to
/// survive the failure of a later page (AC-L10).
final class PokedexState extends Equatable {
  /// Creates the state of the listing. Without arguments, the state of a
  /// screen that has not asked for anything yet.
  const new({
    this.status = PokedexStatus.loading,
    this.entries = const [],
    this.pageCount = 0,
    this.isLoadingPage = false,
    this.hasReachedEnd = false,
    this.pageFailure,
    this.isRefreshing = false,
    this.refreshFailure,
    this.totalCount,
    this.openedCount = 0,
  });

  /// What the screen shows as a whole.
  final PokedexStatus status;

  /// The entries of the pages asked for in this session, as many of them
  /// as are saved, in the order of PokéAPI.
  final List<PokedexEntry> entries;

  /// How many pages were asked for in this session, from the first one.
  final int pageCount;

  /// Whether the last page asked for is still on its way (AC-L8).
  ///
  /// While it is, nothing else is asked for (AC-L9).
  final bool isLoadingPage;

  /// Whether the pages asked for reach the end of the list, so that there
  /// is nothing more to ask for (AC-L11).
  final bool hasReachedEnd;

  /// Why the last page asked for failed, or `null` when it did not.
  ///
  /// The [entries] stay (AC-L10). A [NoConnection] means that going on
  /// needs a connection (AC-O8). While there is a failure, only
  /// `PokedexCubit.retry`, a refresh or the connection coming back ask
  /// again.
  final PokedexFailure? pageFailure;

  /// Whether a refresh is on its way (AC-L14).
  final bool isRefreshing;

  /// Why the last refresh failed, or `null` when it did not or when
  /// another one started. A refresh that fails changes nothing else.
  final PokedexFailure? refreshFailure;

  /// How many Pokémon PokéAPI has in all, or `null` while no page is saved.
  final int? totalCount;

  /// How many Pokémon have their detail saved, which is how many were
  /// opened (AC-L15).
  final int openedCount;

  /// A copy of this state with the given fields replaced.
  ///
  /// The fields that can be `null` take a function, so that they can be
  /// set to `null`.
  PokedexState copyWith({
    PokedexStatus? status,
    List<PokedexEntry>? entries,
    int? pageCount,
    bool? isLoadingPage,
    bool? hasReachedEnd,
    PokedexFailure? Function()? pageFailure,
    bool? isRefreshing,
    PokedexFailure? Function()? refreshFailure,
    int? Function()? totalCount,
    int? openedCount,
  }) => PokedexState(
    status: status ?? this.status,
    entries: entries ?? this.entries,
    pageCount: pageCount ?? this.pageCount,
    isLoadingPage: isLoadingPage ?? this.isLoadingPage,
    hasReachedEnd: hasReachedEnd ?? this.hasReachedEnd,
    pageFailure: pageFailure == null ? this.pageFailure : pageFailure(),
    isRefreshing: isRefreshing ?? this.isRefreshing,
    refreshFailure: refreshFailure == null
        ? this.refreshFailure
        : refreshFailure(),
    totalCount: totalCount == null ? this.totalCount : totalCount(),
    openedCount: openedCount ?? this.openedCount,
  );

  @override
  List<Object?> get props => [
    status,
    entries,
    pageCount,
    isLoadingPage,
    hasReachedEnd,
    pageFailure,
    isRefreshing,
    refreshFailure,
    totalCount,
    openedCount,
  ];
}
