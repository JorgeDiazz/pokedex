import 'package:app_ui/app_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/platform/platform_io.dart'
    if (dart.library.js_interop) 'package:pokedex/app/platform/platform_web.dart'
    as platform;
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
import 'package:pokedex_data/pokedex_data.dart';

import 'fake_network.dart';

/// How long a step waits for the screen to show what it expects.
///
/// A step ends as soon as the screen shows it: the limit only turns a wait
/// that never ends into a failure that says what was missing.
const _timeLimit = Duration(seconds: 30);

/// How the end-to-end tests drive the app: through the screen, as a person
/// does, waiting for what the screen shows instead of for a fixed time.
extension Driving on WidgetTester {
  /// Starts the app as it ships over [network], with a database in memory
  /// so that every run starts empty.
  Future<void> launchApp(FakeNetwork network) => pumpWidget(
    App(
      dependencies: Dependencies.compose(
        httpClient: network.client,
        database: PokedexDatabase(platform.openMemoryDatabase()),
        connectivity: network.connectivity,
      ),
    ),
  );

  /// The translations that the app shows, read from the list, which stays
  /// built under a detail.
  AppLocalizations get l10n =>
      element(find.byType(PokedexView, skipOffstage: false)).l10n;

  /// The row of the list of the Pokémon [id].
  Finder row(int id) => find.byWidgetPredicate(
    (widget) => widget is EntryRow && widget.number == l10n.number(id),
  );

  /// The control labelled [label] for screen readers.
  Finder control(String label) => find.byWidgetPredicate(
    (widget) => widget is Pressable && widget.semanticLabel == label,
  );

  /// The note at the foot of the list that says [message].
  Finder footer(String message) => find.byWidgetPredicate(
    (widget) => widget is FooterNote && widget.message == message,
  );

  /// The notice over every screen that says there is no connection and the
  /// data is saved (AC-O1).
  Finder get offlineNotice => find.byWidgetPredicate(
    (widget) =>
        widget is ConnectionNotice &&
        widget.visible &&
        widget.message == l10n.connectionLost,
  );

  /// The detail on screen, in its own screen or in the second pane.
  Finder get detail => find.byType(PokemonDetailView);

  /// Pumps frames until [finder] matches [matcher], and fails with what is
  /// on screen once [_timeLimit] passes.
  Future<void> waitFor(Finder finder, [Matcher matcher = findsWidgets]) async {
    final clock = Stopwatch()..start();
    while (!matcher.matches(finder, {}) && clock.elapsed < _timeLimit) {
      await pump(const Duration(milliseconds: 50));
    }
    expect(finder, matcher);
  }

  /// Waits until no animation runs and no frame is asked for.
  Future<void> settle() async {
    final clock = Stopwatch()..start();
    bool moving() =>
        binding.hasScheduledFrame || binding.transientCallbackCount > 0;
    while (moving() && clock.elapsed < _timeLimit) {
      await pump(const Duration(milliseconds: 50));
    }
    expect(moving(), isFalse, reason: 'the screen never stopped moving');
  }

  /// Scrolls the list down until [finder] is built, as a person would, and
  /// then brings it fully into sight.
  Future<void> scrollListTo(Finder finder) async {
    final list = find
        .descendant(
          of: find.byType(PokedexView),
          matching: find.byType(Scrollable),
        )
        .first;
    final clock = Stopwatch()..start();
    while (finder.evaluate().isEmpty && clock.elapsed < _timeLimit) {
      await drag(list, const Offset(0, -300));
      await pump(const Duration(milliseconds: 50));
    }
    expect(finder, findsOneWidget);
    await ensureVisible(finder);
    await pump(const Duration(milliseconds: 50));
  }

  /// Shows [finder] inside the detail, which may be taller than the screen,
  /// and taps it.
  Future<void> tapInDetail(Finder finder) async {
    await ensureVisible(finder);
    await pump(const Duration(milliseconds: 50));
    await tap(finder);
  }

  /// Goes back from the detail to the list: with the back button on a
  /// screen of its own, and with the back of the system on two panes,
  /// where there is no button (AC-D5).
  Future<void> goBack() async {
    final button = find.byWidgetPredicate(
      (widget) =>
          widget is AppIconButton && widget.semanticLabel == l10n.backToList,
    );
    if (button.evaluate().isEmpty) {
      await binding.handlePopRoute();
    } else {
      await tap(button);
    }
    await waitFor(detail, findsNothing);
  }
}
