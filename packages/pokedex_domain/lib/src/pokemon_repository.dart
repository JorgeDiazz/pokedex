import 'dart:typed_data';

import 'package:pokedex_domain/src/cancellation_signal.dart';
import 'package:pokedex_domain/src/network_attempt.dart';
import 'package:pokedex_domain/src/pokedex_failure.dart';
import 'package:pokedex_domain/src/pokedex_listing.dart';
import 'package:pokedex_domain/src/pokemon_detail.dart';

/// Reads and synchronizes the data of the Pokédex (decisions 0003 and 0005).
///
/// The local database is the only source of what the screens show (G-D7),
/// so the contract has two halves that never mix:
///
/// * **Reading.** [watchPokedex] and [watchPokemon] are streams of what is
///   saved. Listening to them never makes a request.
/// * **Synchronizing.** [ensurePage], [ensurePokemon] and [refresh] ask
///   PokéAPI and write the answer to the database. They return nothing: the
///   data arrives through the streams, after it is written.
///
/// ## The policy of an `ensure`
///
/// [ensurePage] and [ensurePokemon] do one of three things, by what is saved
/// of that page or of that detail:
///
/// * **Fresh**, saved less than 24 hours ago. Nothing: no request is made
///   and the call completes at once (AC-O5).
/// * **Stale**, saved 24 hours ago or more. The call completes at once, as
///   with a fresh one, and a request revalidates it in the background. If
///   the request answers, the answer replaces what was saved, which is fresh
///   again, and the streams emit it. If it fails, what was saved stays, still
///   stale, and the caller is not told: only [networkAttempts] shows it, and
///   only when the reason is the connection (AC-O6).
/// * **Absent**. The call makes the request and completes once the answer is
///   written. If the request fails, the call throws the failure and nothing
///   is written.
///
/// So an `ensure` throws only when there is nothing saved to show, and every
/// `ensure` of something stale tries to revalidate it again (AC-O10).
///
/// ## Requests and failures
///
/// A request ends when its response is complete. From then on its answer is
/// written and reported to [networkAttempts], whatever happens to the call
/// that started it.
///
/// A request that fails is always one of the five cases of [PokedexFailure],
/// and that is all these operations throw:
///
/// * Every request has a time limit of 10 seconds. If it passes before the
///   response is complete, the request is a [RequestTimeout] (AC-N1).
/// * A request that ends without a complete response before that limit is a
///   [NoConnection], on every platform (AC-N2).
/// * Only [ensurePokemon] and [loadImage] throw [NotFound]. A 404 to the
///   request of a page is a [ServerError].
///
/// The streams of this contract emit no errors. A request that fails shows
/// only in the future of the call that waited for it and in
/// [networkAttempts].
///
/// An error of the database is a bug, and is not a [PokedexFailure]. From a
/// stream it goes to the error reporter (AC-N5) and is not an event that a
/// listener handles. From [refresh] and from an `ensure` of something absent
/// it propagates as it is, through the future of the call, and the request
/// of that call emits nothing in [networkAttempts].
///
/// The repository never asks the system whether there is a connection: a
/// call that needs a request always makes it (AC-N4).
abstract interface class PokemonRepository {
  /// The saved listing, now and after every change.
  ///
  /// Every call returns a new stream for a single listener. When listened
  /// to, it emits the listing as it is saved, which has no entries when
  /// nothing is, and then a new listing every time the database changes
  /// something the listing shows: a page is written or replaced, entries are
  /// deleted, a detail is saved.
  ///
  /// A page is emitted only after it is written (G-D7), and a page that is
  /// replaced arrives as one change, never half replaced. Two listings in a
  /// row may be equal. The stream emits no errors and does not close: the
  /// listener cancels its subscription.
  ///
  /// A listener that asked for `n` pages reads everything it shows from the
  /// last listing, never from the calls it made:
  ///
  /// * Its entries are [PokedexListing.firstPages] of `n`.
  /// * It reached the end of the list when [PokedexListing.endsWithin] of
  ///   `n` says so (AC-L11).
  /// * It leaves its loading state when its `ensurePage(0)` completed and
  ///   this stream delivered a listing that has entries or that
  ///   [PokedexListing.isKnownEmpty], which is the empty state (AC-L7). The
  ///   two can happen in either order.
  Stream<PokedexListing> watchPokedex();

  /// Makes sure that the page number [page] of the listing is saved,
  /// following the policy of an `ensure`.
  ///
  /// Pages are numbered from 0 and page `n` is the response to
  /// `GET /pokemon?limit=20&offset=20n`: its size is [pokedexPageSize]
  /// (AC-L1).
  ///
  /// Pages are ensured in order: [page] is 0, or the number that follows a
  /// page that is already saved. That is what keeps
  /// [PokedexListing.entries] without gaps, and the repository does not
  /// check it.
  ///
  /// Returns nothing: the page arrives through [watchPokedex]. The entries
  /// of an absent page are written before the future completes, but the
  /// stream may emit them before or after it does. A page past the end of
  /// the list is saved as a page with no entries and no page after it.
  ///
  /// The revalidation of a stale page replaces only the entries of that
  /// page and, when it turns out to be the last one, deletes the entries
  /// saved after it. One page never waits for another: while a page is
  /// revalidated, any other can be ensured (AC-O6).
  ///
  /// Throws a [PokedexFailure] only when the page is absent and its request
  /// fails. It is never a [NotFound].
  ///
  /// Two calls for the same absent page at the same time may make two
  /// requests. Asking only once is up to the caller (AC-L9).
  Future<void> ensurePage(int page);

  /// The saved detail of the Pokémon [id], now and after every change.
  ///
  /// Every call returns a new stream for a single listener. When listened
  /// to, it emits the saved detail, or `null` when there is none, and then
  /// emits again every time that detail is written or replaced. A stale
  /// detail is emitted like a fresh one, and two details in a row may be
  /// equal.
  ///
  /// A detail is emitted only after it is written (G-D7). The stream emits
  /// no errors and does not close: the listener cancels its subscription.
  ///
  /// The first event decides what a detail screen shows from the first
  /// instant (AC-D7):
  ///
  /// * The number, always: it is the [id].
  /// * The name and the sprite, when the Pokémon is already known. Either
  ///   the screen was opened from a row of the listing, and the composition
  ///   in `lib/app` handed it the `PokedexEntry` of that row, or its detail
  ///   is saved and is this first event.
  /// * On a direct link to a Pokémon that was never saved, the first event
  ///   is `null`: the name and the sprite appear when the detail arrives,
  ///   after [ensurePokemon].
  Stream<PokemonDetail?> watchPokemon(int id);

  /// Makes sure that the detail of the Pokémon [id] is saved, following the
  /// policy of an `ensure`.
  ///
  /// Returns nothing: the detail arrives through [watchPokemon]. An absent
  /// detail is written before the future completes, but the stream may emit
  /// it before or after it does. For a Pokémon that was never saved, that
  /// is when its name and its sprite become known (AC-D7).
  ///
  /// Throws a [PokedexFailure] only when the detail is absent and its
  /// request fails. It is a [NotFound] when no Pokémon has that id (AC-D3),
  /// which is not remembered: the next call asks again.
  ///
  /// [cancellation] is the signal of the caller, the same one in all its
  /// calls. It abandons the request of this call, the one that an absent
  /// detail waits for or the one that revalidates a stale detail in the
  /// background (AC-N1):
  ///
  /// * If it is already cancelled, the call makes no request and completes
  ///   normally.
  /// * If it is cancelled while the request is in flight, the request is
  ///   aborted, nothing is written, [networkAttempts] emits nothing for it
  ///   and the future completes normally, without a failure: the caller
  ///   knows that it cancelled.
  /// * Once the response is complete the request has ended: the detail is
  ///   written and reported, whatever the signal says.
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation});

  /// The bytes of the image at [url], as the file that the server sends.
  ///
  /// [url] is a `PokedexEntry.spriteUrl`, a [PokemonDetail.spriteUrl] or a
  /// [PokemonDetail.artworkUrl].
  ///
  /// * If the image is saved, returns its bytes without a request (AC-O4).
  /// * If it is not, downloads it, saves it and returns it.
  /// * If the server answers that it does not exist, that is saved too, for
  ///   24 hours: this call throws [NotFound], and so do the calls of those
  ///   24 hours, without a request. After them the next call asks again
  ///   (AC-L13).
  ///
  /// A saved image never goes stale, because its address names its content.
  /// It only leaves when the saved images go over 50 MB: the ones returned
  /// longest ago go first (AC-O12), and asking for one of them downloads it
  /// again.
  ///
  /// Throws the [PokedexFailure] of the download when it fails. Only a
  /// [NotFound] is remembered; after any other failure the next call tries
  /// again.
  Future<Uint8List> loadImage(Uri url);

  /// Asks for the first page again, whatever its age, and marks every other
  /// saved page as stale (AC-L14).
  ///
  /// The call waits for the request. When it answers, the first page is
  /// replaced and the other pages are marked in one change, so each of them
  /// is revalidated the next time it is ensured. If the first page turns out
  /// to be the last one, the entries saved after it are deleted. Returns
  /// nothing: the new first page arrives through [watchPokedex], and the
  /// caller goes back to one page asked for. The saved details and images
  /// are not touched.
  ///
  /// Throws the [PokedexFailure] of the request when it fails, which is
  /// never a [NotFound]. Then nothing that is saved changes, and no page is
  /// marked.
  Future<void> refresh();

  /// What each request of this repository says about the connection, as the
  /// request ends, and when that request began.
  ///
  /// It is a broadcast stream without replay: it takes any number of
  /// listeners and each one gets only what is emitted while it listens, so
  /// it is listened to before the first `ensure`. It emits one event for
  /// every request of a page, a detail or an image, whether a call waits for
  /// it or it runs in the background:
  ///
  /// * [NetworkOutcome.reached] when a complete response arrived, also when
  ///   it made the request a [NotFound], a [ServerError] or an
  ///   [UnexpectedResponse].
  /// * [NetworkOutcome.noConnection] when the request failed as a
  ///   [NoConnection].
  ///
  /// A request that ran out of time or was cancelled emits nothing: it says
  /// nothing about the connection. A call that makes no request emits
  /// nothing either.
  ///
  /// Every event carries [NetworkAttempt.startedAt], the moment its request
  /// began: a request that left without a network can fail after the network
  /// came back, and that failure says nothing about the connection of now
  /// (AC-O10).
  ///
  /// It is the only place where a background revalidation that failed shows
  /// (AC-O1). The stream emits no errors and does not close.
  Stream<NetworkAttempt> get networkAttempts;
}
