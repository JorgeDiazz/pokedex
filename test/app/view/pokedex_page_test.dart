import 'dart:async';
import 'dart:math' as math;

import 'package:app_ui/app_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// A PNG of one transparent pixel: the repository holds no image of a
/// Pokémon (G-U2).
final _pixel = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const _phone = Size(390, 844);
const _phoneOnItsSide = Size(844, 390);
const _narrow = Size(839, 800);
const _wide = Size(1280, 800);

/// A large tablet held upright: two panes, and a detail taller than wide.
const _tabletUpright = Size(1024, 1366);

/// The system removes animations, as every test of a screen runs (G-T8):
/// Flutter shortens the transitions of the routes too.
const _noAnimations = FakeAccessibilityFeatures(disableAnimations: true);

/// Full motion, to see a flight.
const _fullMotion = FakeAccessibilityFeatures();

/// The system asks for less motion, as iOS does: the transitions keep their
/// time, and the app reduces each moment itself (AC-M5).
const _reducedMotion = FakeAccessibilityFeatures(reduceMotion: true);

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

class _FakeConnectionMonitor implements ConnectionMonitor {
  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

/// A Pokédex of 100 Pokémon held in memory: a page that is ensured is
/// saved and the listing is emitted again, as the database would. Every
/// detail is saved, and arrives once [detailGate] lets it.
class _FakePokemonRepository implements PokemonRepository {
  static const _count = 100;

  final List<PokedexEntry> _entries = [
    for (var id = 1; id <= _count; id++)
      PokedexEntry(
        id: id,
        name: 'pokemon-$id',
        spriteUrl: Uri(scheme: 'test', path: '$id'),
        types: const [],
      ),
  ];

  /// While set, the details wait for it.
  Completer<void>? detailGate;

  int _savedPages = 0;

  late final StreamController<PokedexListing> _listings =
      StreamController.broadcast(
        sync: true,
        onListen: () => _listings.add(_listing),
      );

  PokedexListing get _listing {
    final count = math.min(_savedPages * pokedexPageSize, _count);
    return PokedexListing(
      entries: _entries.take(count).toList(),
      hasNextPage: count < _count,
      totalCount: _savedPages == 0 ? null : _count,
      openedCount: 0,
    );
  }

  @override
  Stream<PokedexListing> watchPokedex() => _listings.stream;

  @override
  Future<void> ensurePage(int page) async {
    if (page < _savedPages) return;
    _savedPages = page + 1;
    _listings.add(_listing);
  }

  /// Whether a saved detail arrives the moment it is watched, so that the
  /// detail shows loaded, with all its controls, from its first frame.
  bool detailsAtOnce = false;

  /// While set, no detail is saved and asking for one fails with it.
  PokedexFailure? detailFailure;

  @override
  Stream<PokemonDetail?> watchPokemon(int id) => detailFailure != null
      ? const Stream.empty()
      : detailsAtOnce
      ? _AtOnce(_detailOf(id))
      : _whenLetThrough(id);

  Stream<PokemonDetail?> _whenLetThrough(int id) async* {
    await detailGate?.future;
    yield _detailOf(id);
  }

  PokemonDetail _detailOf(int id) => PokemonDetail(
    id: id,
    name: 'pokemon-$id',
    spriteUrl: Uri(scheme: 'test', path: '$id'),
    artworkUrl: null,
    types: const [PokemonType.fire],
    heightMeters: 1,
    weightKilograms: 10,
    abilities: const [PokemonAbility(name: 'blaze', isHidden: false)],
    stats: const PokemonStats(
      hp: 50,
      attack: 50,
      defense: 50,
      specialAttack: 50,
      specialDefense: 50,
      speed: 50,
    ),
  );

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) async {
    await detailGate?.future;
    if (detailFailure case final failure?) throw failure;
  }

  /// The bytes of every image served, by its address, in the order of the
  /// requests: each request gets bytes of its own.
  final served = <Uri, List<Uint8List>>{};

  @override
  Future<Uint8List> loadImage(Uri url) async {
    final bytes = Uint8List.fromList(_pixel);
    (served[url] ??= []).add(bytes);
    return bytes;
  }

  @override
  Future<void> refresh() async {}

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();
}

/// A stream that hands its only event to whoever listens before `listen`
/// returns, which no [StreamController] does.
class _AtOnce<T> extends Stream<T> {
  new(this._event);

  final T _event;

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    onData?.call(_event);
    return Stream<T>.empty().listen(null, onDone: onDone);
  }
}

void main() {
  group(PokedexPage, () {
    late _FakePokemonRepository repository;

    setUp(() => repository = _FakePokemonRepository());

    Future<void> pumpApp(
      WidgetTester tester, {
      Size size = _phone,
      String location = '/',
      AccessibilityFeatures features = _noAnimations,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher
        ..defaultRouteNameTestValue = location
        ..localesTestValue = [const Locale('en')]
        ..accessibilityFeaturesTestValue = features;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        App(
          dependencies: Dependencies(
            repository: repository,
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> resize(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
    }

    String location(WidgetTester tester) =>
        GoRouter.of(tester.element(find.byType(PokedexPage))).state.uri.path;

    Finder row(int id) => find.widgetWithText(EntryRow, _l10nNumber(id));

    Finder detail() => find.byType(PokemonDetailView);

    Finder backButton() => find.byWidgetPredicate(
      (widget) =>
          widget is AppIconButton && widget.semanticLabel == _l10n.backToList,
    );

    /// What [finder] finds inside the list: a sprite in flight is above
    /// both pages, not in its row.
    Finder inTheList(Finder finder) =>
        find.descendant(of: find.byType(PokedexView), matching: finder);

    int? detailId(WidgetTester tester) =>
        tester.element(detail()).read<PokemonDetailCubit>().state.id;

    PokedexCubit list(WidgetTester tester) => tester
        .element(find.byType(PokedexView, skipOffstage: false))
        .read<PokedexCubit>();

    ScrollPosition scroll(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(PokedexView, skipOffstage: false),
            matching: find.byType(Scrollable),
            skipOffstage: false,
          ),
        )
        .position;

    /// The id of the row at the top of the list: the first one whose bottom
    /// is under the top of the list.
    int firstVisibleRow(WidgetTester tester) {
      final top = tester.getTopLeft(find.byType(PokedexView)).dy;
      final rows = [
        for (final element in find.byType(EntryRow).evaluate())
          (
            (element.widget as EntryRow).number,
            tester.getRect(find.byElementPredicate((it) => it == element)),
          ),
      ]..sort((a, b) => a.$2.top.compareTo(b.$2.top));
      final (number, _) = rows.firstWhere((it) => it.$2.bottom > top + 1);
      return int.parse(number.substring(1));
    }

    /// Scrolls the list so that the row [id] is at its top, a third of it
    /// gone.
    Future<void> scrollTo(WidgetTester tester, int id) async {
      await tester.scrollUntilVisible(
        row(id),
        100,
        scrollable: find.descendant(
          of: find.byType(PokedexView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      final position = scroll(tester);
      final rowTop = tester.getTopLeft(row(id)).dy;
      final listTop = tester.getTopLeft(find.byType(PokedexView)).dy;
      final height = tester.getSize(row(id)).height;
      position.jumpTo(position.pixels + rowTop - listTop + height / 3);
      await tester.pumpAndSettle();
    }

    /// The sprite of the row [id], wherever it flies: the image drawn from
    /// the bytes that the row asked for first.
    Finder spriteOf(int id) {
      final bytes = repository.served[Uri(scheme: 'test', path: '$id')]?.first;
      return find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is MemoryImage &&
            identical((widget.image as MemoryImage).bytes, bytes),
      );
    }

    group('one column', () {
      testWidgets('AC-R2 under 840 px the list takes the whole screen', (
        tester,
      ) async {
        await pumpApp(tester, size: _narrow);

        expect(
          tester.getSize(find.byType(PokedexView)).width,
          equals(_narrow.width),
        );
        expect(detail(), findsNothing);
      });

      testWidgets('AC-R2 under 840 px a detail opens as a screen of its own, '
          'over the list', (tester) async {
        await pumpApp(tester, size: _narrow);

        await tester.tap(row(3));
        await tester.pumpAndSettle();

        expect(location(tester), equals('/pokemon/3'));
        expect(detailId(tester), equals(3));
        expect(tester.getSize(detail()).width, equals(_narrow.width));
        expect(find.byType(PokedexView), findsNothing);
      });

      testWidgets('AC-D5 the back button returns to / with the list where '
          'it was', (tester) async {
        await pumpApp(tester);
        await scrollTo(tester, 12);
        final before = firstVisibleRow(tester);
        await tester.tap(row(13));
        await tester.pumpAndSettle();

        await tester.tap(backButton());
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(detail(), findsNothing);
        expect(firstVisibleRow(tester), equals(before));
      });

      testWidgets('AC-D5 the back of the system returns from a detail to /', (
        tester,
      ) async {
        await pumpApp(tester, location: '/pokemon/7');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(detail(), findsNothing);
      });

      testWidgets('AC-D5 the gesture back of a detail takes the URL to /', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(row(2));
        await tester.pumpAndSettle();

        tester
            .state<NavigatorState>(
              find
                  .ancestor(of: detail(), matching: find.byType(Navigator))
                  .first,
            )
            .pop();
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(detail(), findsNothing);
      });

      testWidgets('AC-M1 opening a detail flies the sprite of its row to the '
          'poster', (tester) async {
        await pumpApp(tester, features: _fullMotion);
        final sprite = spriteOf(2);
        final from = tester.getRect(sprite);

        await tester.tap(row(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        expect(sprite, findsOneWidget);
        expect(inTheList(sprite), findsNothing);
        expect(tester.getRect(sprite), isNot(equals(from)));
      });

      testWidgets('AC-M1 closing a detail flies the sprite back to its row', (
        tester,
      ) async {
        await pumpApp(tester, features: _fullMotion);
        final sprite = spriteOf(2);
        final row2 = tester.getRect(sprite);
        await tester.tap(row(2));
        await tester.pumpAndSettle();

        await tester.tap(backButton());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(sprite, findsOneWidget);
        expect(inTheList(sprite), findsNothing);
        expect(tester.getRect(sprite), isNot(equals(row2)));
        await tester.pumpAndSettle();
        expect(tester.getRect(sprite), equals(row2));
      });

      testWidgets('AC-M1 AC-M5 under reduced motion the sprite does not fly '
          'and the detail fades in', (tester) async {
        await pumpApp(tester, features: _reducedMotion);
        final sprite = spriteOf(2);
        final from = tester.getRect(sprite);

        await tester.tap(row(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(inTheList(sprite), findsOneWidget);
        expect(tester.getRect(sprite), equals(from));
        expect(
          find.ancestor(of: detail(), matching: find.byType(FadeTransition)),
          findsWidgets,
        );
        await tester.pump(AppMotion.lessMotion.quick);
        expect(find.byType(PokedexView), findsNothing);
      });
    });

    group('two panes', () {
      testWidgets('AC-R3 from 840 px with nothing selected the right pane is '
          'the cover, with the keyboard shortcuts', (tester) async {
        await pumpApp(tester, size: const Size(840, 800));

        expect(find.byType(Cover), findsOneWidget);
        expect(find.text(_l10n.coverTitle.toUpperCase()), findsOneWidget);
        for (final key in [
          _l10n.keyTab,
          _l10n.keyUp,
          _l10n.keyDown,
          _l10n.keyEnter,
          _l10n.keyEscape,
        ]) {
          expect(find.widgetWithText(KeyCap, key), findsOneWidget);
        }
        expect(
          tester.getTopRight(find.byType(PokedexView)).dx,
          lessThan(tester.getTopLeft(find.byType(Cover)).dx),
        );
      });

      testWidgets('AC-R3 from 840 px the list stays at the left and the '
          'selected detail opens at the right', (tester) async {
        await pumpApp(tester, size: _wide);

        await tester.tap(row(4));
        await tester.pumpAndSettle();

        expect(location(tester), equals('/pokemon/4'));
        expect(detailId(tester), equals(4));
        expect(find.byType(Cover), findsNothing);
        expect(
          tester.getTopRight(find.byType(PokedexView)).dx,
          lessThan(tester.getTopLeft(detail()).dx),
        );
      });

      testWidgets('AC-R3 the list takes 30 % of the width next to a detail, '
          'between 320 and 400 px', (tester) async {
        for (final (window, list) in [
          (const Size(900, 800), AppSizes.listPaneMin),
          (_wide, _wide.width * AppLayout.listShare),
          (const Size(1600, 900), AppSizes.listPaneMax),
        ]) {
          await pumpApp(tester, size: window);

          expect(
            tester.getSize(find.byType(PokedexView)).width,
            moreOrLessEquals(list),
            reason: '$window',
          );
        }
      });

      testWidgets('AC-R8 from 150 % of text a wide window shows one pane, so '
          'that the names fit', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue =
            AppBreakpoints.largeText;
        await pumpApp(tester, size: _wide);

        expect(find.byType(Cover), findsNothing);
        expect(
          tester.getSize(find.byType(PokedexView)).width,
          equals(_wide.width),
        );
      });

      testWidgets('AC-R3 the selected row is inverted next to its detail', (
        tester,
      ) async {
        await pumpApp(tester, size: _wide, location: '/pokemon/4');

        expect(tester.widget<EntryRow>(row(4)).selected, isTrue);
        expect(tester.widget<EntryRow>(row(3)).selected, isFalse);
      });

      testWidgets('AC-R10 a detail opened with the pointer next to the list '
          'is announced once, politely', (tester) async {
        final announcements = <Map<Object?, Object?>>[];
        tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
          SystemChannels.accessibility,
          (message) async {
            final data = (message! as Map<Object?, Object?>)['data'];
            announcements.add(data! as Map<Object?, Object?>);
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
        );
        await pumpApp(tester, size: _wide);

        await tester.tap(row(4));
        await tester.pumpAndSettle();

        expect(
          announcements.map((it) => it['message']),
          equals([_l10n.entryLabel('Pokemon 4', 4)]),
        );
        // A polite announcement carries no level: only an assertive one does.
        expect(announcements.single['assertiveness'], isNull);
      });

      testWidgets('AC-D5 the back of the system clears the selection', (
        tester,
      ) async {
        await pumpApp(tester, size: _wide, location: '/pokemon/4');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(find.byType(Cover), findsOneWidget);
      });

      testWidgets('AC-M1 a copy of the sprite of the row crosses to the '
          'poster next to the list', (tester) async {
        await pumpApp(tester, size: _wide, features: _fullMotion);
        final sprite = spriteOf(2);
        final from = tester.getRect(sprite);

        await tester.tap(row(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final copies = sprite.evaluate().map(
          (element) =>
              tester.getRect(find.byElementPredicate((it) => it == element)),
        );
        expect(copies, hasLength(2));
        expect(copies.where((rect) => rect != from), hasLength(1));
        await tester.pumpAndSettle();
        expect(sprite, findsOneWidget);
      });

      testWidgets('AC-M1 a flight cut by a change of layout does not fly '
          'again when the panes come back', (tester) async {
        await pumpApp(tester, size: _wide, features: _fullMotion);
        final sprite = spriteOf(2);
        await tester.tap(row(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        tester.view.physicalSize = _narrow;
        await tester.pump();
        tester.view.physicalSize = _wide;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(sprite, findsOneWidget);
        expect(inTheList(sprite), findsOneWidget);
      });

      testWidgets('AC-M1 AC-M5 under reduced motion no copy crosses to the '
          'poster', (tester) async {
        await pumpApp(tester, size: _wide, features: _reducedMotion);
        final sprite = spriteOf(2);

        await tester.tap(row(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(sprite, findsOneWidget);
      });
    });

    group('across layouts', () {
      testWidgets('AC-R4 crossing 840 px keeps the rows, the selection and '
          'the row at the top of the list', (tester) async {
        await pumpApp(tester, size: const Size(800, 1280));
        await scrollTo(tester, 21);
        final rows = list(tester).state.entries.length;
        final before = firstVisibleRow(tester);

        await resize(tester, const Size(1280, 800));

        expect(find.byType(Cover), findsOneWidget);
        expect(list(tester).state.entries.length, equals(rows));
        expect(firstVisibleRow(tester), equals(before));
      });

      testWidgets('AC-R4 turning a phone keeps the row at the top of the '
          'list', (tester) async {
        await pumpApp(tester);
        await scrollTo(tester, 21);
        final before = firstVisibleRow(tester);

        await resize(tester, _phoneOnItsSide);

        expect(firstVisibleRow(tester), equals(before));
      });

      testWidgets('AC-R4 a detail next to the list stays selected when the '
          'window narrows, over the list, and back', (tester) async {
        await pumpApp(tester, size: _wide, location: '/pokemon/9');

        await resize(tester, _narrow);

        expect(location(tester), equals('/pokemon/9'));
        expect(detailId(tester), equals(9));
        expect(find.byType(PokedexView), findsNothing);

        await resize(tester, _wide);

        expect(detailId(tester), equals(9));
        expect(find.byType(PokedexView), findsOneWidget);
      });

      testWidgets('AC-R4 the list comes back from under a detail at the row '
          'it showed, though the window changed meanwhile', (tester) async {
        await pumpApp(tester);
        await scrollTo(tester, 21);
        final before = firstVisibleRow(tester);
        await tester.tap(row(22));
        await tester.pumpAndSettle();

        await resize(tester, _phoneOnItsSide);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(firstVisibleRow(tester), equals(before));
      });
    });

    group('keyboard and pointer', () {
      FocusNode? primaryFocus() => FocusManager.instance.primaryFocus;

      bool focusIsIn(Finder finder) {
        final context = primaryFocus()?.context;
        if (context == null) return false;
        return find
            .ancestor(
              of: find.byElementPredicate((it) => it == context),
              matching: finder,
            )
            .evaluate()
            .isNotEmpty;
      }

      Future<void> focusRow(WidgetTester tester, int id) async {
        Focus.of(
          tester.element(
            find.descendant(of: row(id), matching: find.text(_l10nNumber(id))),
          ),
        ).requestFocus();
        await tester.pump();
      }

      testWidgets('AC-R5 next to the list, Tab goes through one pane and '
          'then the other, never back and forth between them', (tester) async {
        await pumpApp(tester, size: _wide, location: '/pokemon/3');
        final panes = <String>[];

        for (var press = 0; press < 30; press++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          panes.add(
            focusIsIn(detail())
                ? 'detail'
                : focusIsIn(find.byType(PokedexView))
                ? 'list'
                : 'neither',
          );
        }
        final runs = [
          for (final (index, pane) in panes.indexed)
            if (index == 0 || pane != panes[index - 1]) pane,
        ];

        expect(runs, isNot(contains('neither')));
        expect(runs.length, lessThanOrEqualTo(2), reason: '$panes');
      });

      testWidgets('AC-R5 the list takes the arrows to move the focus, which '
          'on the web would scroll it', (tester) async {
        await pumpApp(tester, size: _wide);

        // The shortcuts of the page itself: the ones of the app above it map
        // the arrows to the focus everywhere but on the web.
        final shortcuts = find
            .ancestor(
              of: find.byType(PokedexView),
              matching: find.byType(Shortcuts),
            )
            .evaluate()
            .where(
              (element) =>
                  element.findAncestorWidgetOfExactType<PokedexPage>() != null,
            )
            .map((element) => (element.widget as Shortcuts).shortcuts)
            .firstWhere(
              (map) => map.containsKey(
                const SingleActivator(LogicalKeyboardKey.arrowDown),
              ),
            );

        expect(
          shortcuts[const SingleActivator(LogicalKeyboardKey.arrowDown)],
          isA<DirectionalFocusIntent>().having(
            (intent) => intent.direction,
            'direction',
            TraversalDirection.down,
          ),
        );
        expect(
          shortcuts[const SingleActivator(LogicalKeyboardKey.arrowUp)],
          isA<DirectionalFocusIntent>().having(
            (intent) => intent.direction,
            'direction',
            TraversalDirection.up,
          ),
        );
      });

      testWidgets('AC-R5 the arrows move the focus along the rows', (
        tester,
      ) async {
        await pumpApp(tester, size: _wide);
        await focusRow(tester, 3);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();

        expect(focusIsIn(row(4)), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();

        expect(focusIsIn(row(3)), isTrue);
      });

      testWidgets('AC-R5 Enter opens the focused row and takes the focus into '
          'its detail', (tester) async {
        await pumpApp(tester, size: _wide);
        await focusRow(tester, 3);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(location(tester), equals('/pokemon/3'));
        expect(focusIsIn(detail()), isTrue);
      });

      // Its controls come before the name, after it, and on both sides.
      for (final (layout, size) in [
        ('next to the list, wider than tall', _wide),
        ('next to the list, taller than wide', _tabletUpright),
        ('over the list', _phone),
      ]) {
        testWidgets('AC-R5 Enter takes the focus to the name of the detail '
            '$layout, the first thing it reads, though its controls show '
            'from the start', (tester) async {
          repository.detailsAtOnce = true;
          await pumpApp(tester, size: size);
          await focusRow(tester, 3);

          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          expect(focusIsIn(find.byType(Poster)), isTrue);
        });
      }

      for (final (layout, size, first) in [
        (
          'next to the list',
          _wide,
          find.byWidgetPredicate(
            (widget) => widget is AppButton && widget.label == _l10n.retry,
          ),
        ),
        ('over the list', _phone, backButton()),
      ]) {
        testWidgets('AC-R5 Enter takes the focus to the first control of a '
            'detail $layout that shows a state instead of its poster', (
          tester,
        ) async {
          repository.detailFailure = const NoConnection();
          await pumpApp(tester, size: size);
          await focusRow(tester, 3);

          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          expect(focusIsIn(first), isTrue);
        });
      }

      testWidgets('AC-R5 Escape closes the detail and gives the focus back to '
          'its row', (tester) async {
        await pumpApp(tester, size: _wide);
        await focusRow(tester, 3);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(focusIsIn(row(3)), isTrue);
      });

      testWidgets('AC-R5 Enter takes the focus into a detail over the list, '
          'and Escape back to its row', (tester) async {
        await pumpApp(tester);
        await focusRow(tester, 3);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(focusIsIn(detail()), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(location(tester), equals('/'));
        expect(focusIsIn(row(3)), isTrue);
      });

      testWidgets('AC-R5 the focus enters a detail that had no control yet '
          'once it shows one', (tester) async {
        repository.detailGate = Completer();
        await pumpApp(tester, size: _wide);
        await focusRow(tester, 3);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();

        repository.detailGate?.complete();
        await tester.pumpAndSettle();

        expect(focusIsIn(detail()), isTrue);
      });

      testWidgets(
        'AC-R3 the cover previews the row under the pointer, and invites '
        'again when the pointer leaves',
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
        (tester) async {
          await pumpApp(tester, size: _wide);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);

          await mouse.moveTo(tester.getCenter(row(3)));
          await tester.pumpAndSettle();

          expect(find.text(_l10n.coverPreview.toUpperCase()), findsOneWidget);
          expect(find.text('POKEMON 3'), findsWidgets);
          expect(
            find.descendant(
              of: find.byType(Cover),
              matching: find.text('0003'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byType(Cover),
              matching: find.byType(Image),
            ),
            findsOneWidget,
          );

          await mouse.moveTo(tester.getCenter(find.byType(Cover)));
          await tester.pumpAndSettle();

          expect(find.text(_l10n.coverTitle.toUpperCase()), findsOneWidget);
        },
      );

      testWidgets(
        'AC-R3 the cover previews the row that has the focus of the keyboard',
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
        (tester) async {
          await pumpApp(tester, size: _wide);

          await focusRow(tester, 5);
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: find.byType(Cover),
              matching: find.text('0005'),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'AC-R6 where there is a pointer, the scrollbar of the list stays in '
        'sight in a room of its own, beside the refresh button',
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
        (tester) async {
          await pumpApp(tester, size: _wide);

          final bar = tester.widget<Scrollbar>(
            find
                .descendant(
                  of: find.byType(PokedexView),
                  matching: find.byType(Scrollbar),
                )
                .first,
          );
          final refresh = tester.getRect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is AppIconButton &&
                  widget.semanticLabel == _l10n.refreshList,
            ),
          );
          final list = tester.getRect(find.byType(PokedexView));

          expect(bar.thumbVisibility, isTrue);
          expect(
            refresh.right,
            lessThanOrEqualTo(list.right - AppSizes.scrollbarGutter),
          );
          expect(refresh.width, greaterThanOrEqualTo(AppSizes.touchTarget));
        },
      );

      testWidgets(
        'AC-R6 a row answers the pointer with its tone and the cursor of '
        'what can be pressed',
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
        (tester) async {
          await pumpApp(tester, size: _wide);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);

          await mouse.moveTo(tester.getCenter(row(3)));
          await tester.pumpAndSettle();

          expect(
            RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
            equals(SystemMouseCursors.click),
          );
          final tone = tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: row(3),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          expect(
            (tone.decoration as BoxDecoration?)?.color,
            equals(AppColors.light.paperDim),
          );
        },
      );
    });

    group('tab title', () {
      late List<String> titles;

      setUp(() => titles = []);

      void recordTitles(WidgetTester tester) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method ==
                'SystemChrome.setApplicationSwitcherDescription') {
              titles.add((call.arguments as Map)['label'] as String);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
      }

      testWidgets('AC-R7 the tab is titled with the name of the Pokémon on '
          'its detail and "Pokédex" on the list', (tester) async {
        recordTitles(tester);
        await pumpApp(tester, size: _wide);

        expect(titles.last, equals('Pokédex'));

        await tester.tap(row(3));
        await tester.pumpAndSettle();

        expect(titles.last, equals('Pokemon 3'));

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(titles.last, equals('Pokédex'));
      });

      testWidgets('AC-R7 a deep link titles the tab once the detail tells '
          'the name', (tester) async {
        recordTitles(tester);
        await pumpApp(tester, location: '/pokemon/55');

        expect(titles.last, equals('Pokemon 55'));
      });
    });

    testWidgets('AC-D7 a detail reached without its row, as from the history '
        'of the browser, shows the name of the row in the list at once', (
      tester,
    ) async {
      repository.detailGate = Completer();
      await pumpApp(tester, size: _wide);

      GoRouter.of(tester.element(find.byType(PokedexPage))).go('/pokemon/5');
      await tester.pump();

      expect(
        tester.element(detail()).read<PokemonDetailCubit>().state.entry?.name,
        equals('pokemon-5'),
      );
    });
  });
}

String _l10nNumber(int id) => '#${'$id'.padLeft(4, '0')}';
