import 'dart:async';
import 'dart:math' as math;

import 'package:app_ui/app_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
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

class _FakeConnectionMonitor implements ConnectionMonitor {
  final statuses = StreamController<ConnectionStatus>.broadcast(sync: true);

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

/// A repository over a Pokédex held in memory: a page that is ensured is
/// saved and the listing is emitted again, as the database would.
class _FakePokemonRepository implements PokemonRepository {
  new(this.all);

  /// Every Pokémon that PokéAPI has, in its order.
  List<PokedexEntry> all;

  /// How many pages are saved.
  int savedPages = 0;

  /// The pages asked for, in the order of the calls.
  final ensuredPages = <int>[];

  /// How many refreshes were asked for.
  int refreshes = 0;

  /// The images asked for, in the order of the calls.
  final images = <Uri>[];

  /// How a page request fails, or `null` when it answers.
  PokedexFailure? Function(int page) pageFailure = (_) => null;

  /// How a refresh fails, or `null` when it answers.
  PokedexFailure? refreshFailure;

  /// What the request of an image does.
  Future<Uint8List> Function(Uri url) onLoadImage = (_) async => _pixel;

  /// While set, page requests wait for it.
  Completer<void>? gate;

  /// While set, refreshes wait for it.
  Completer<void>? refreshGate;

  late final StreamController<PokedexListing> _listings =
      StreamController.broadcast(
        sync: true,
        onListen: () => _listings.add(_listing),
      );

  PokedexListing get _listing {
    final count = math.min(savedPages * pokedexPageSize, all.length);
    return PokedexListing(
      entries: all.take(count).toList(),
      hasNextPage: count < all.length,
      totalCount: savedPages == 0 ? null : all.length,
      openedCount: all.where((entry) => entry.primaryType != null).length,
    );
  }

  @override
  Stream<PokedexListing> watchPokedex() => _listings.stream;

  @override
  Future<void> ensurePage(int page) async {
    ensuredPages.add(page);
    await gate?.future;
    if (pageFailure(page) case final failure?) throw failure;
    if (page >= savedPages) {
      savedPages = page + 1;
      _listings.add(_listing);
    }
  }

  @override
  Future<void> refresh() async {
    refreshes++;
    await refreshGate?.future;
    if (refreshFailure case final failure?) throw failure;
    savedPages = math.max(savedPages, 1);
    _listings.add(_listing);
  }

  @override
  Future<Uint8List> loadImage(Uri url) {
    images.add(url);
    return onLoadImage(url);
  }

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The Cubit of the list, counting the retries that the screen asks for.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _CountingPokedexCubit extends PokedexCubit {
  new({required super.repository, required super.connectionMonitor});

  /// How many retries the screen asked for.
  int _retries = 0;

  @override
  Future<void> retry() {
    _retries++;
    return super.retry();
  }
}

/// [count] Pokémon with the ids from 1 on.
List<PokedexEntry> _pokedex(
  int count, {
  Map<int, PokemonType> opened = const {},
}) => [
  for (var id = 1; id <= count; id++)
    PokedexEntry(
      id: id,
      name: 'pokemon-$id',
      spriteUrl: Uri.parse('https://sprites.test/$id.png'),
      primaryType: opened[id],
    ),
];

const _phone = Size(390, 844);

/// The platforms where the list is pulled down to refresh.
const _mobile = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});
const _english = Locale('en');

void main() {
  group(PokedexView, () {
    late _FakePokemonRepository repository;
    late _FakeConnectionMonitor monitor;
    late List<(PokedexEntry, Offset?)> selected;
    late List<String?> haptics;
    final l10n = lookupAppLocalizations(_english);

    setUp(() {
      repository = _FakePokemonRepository(_pokedex(45));
      monitor = _FakeConnectionMonitor();
      selected = [];
      haptics = [];
    });

    /// Pumps the list over a real Cubit and opens it.
    Future<_CountingPokedexCubit> pumpList(
      WidgetTester tester, {
      Size size = _phone,
      Locale locale = _english,
      bool reducedMotion = true,
      double textScale = 1,
      StorageStatus storage = StorageStatus.persistent,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String?);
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
      final cubit = _CountingPokedexCubit(
        repository: repository,
        connectionMonitor: monitor,
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<PokemonRepository>.value(value: repository),
            RepositoryProvider<ConnectionMonitor>.value(value: monitor),
            RepositoryProvider<StorageStatus>.value(value: storage),
          ],
          child: BlocProvider<PokedexCubit>.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: reducedMotion,
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child!,
              ),
              home: PokedexView(
                onEntrySelected: (entry, position) =>
                    selected.add((entry, position)),
              ),
            ),
          ),
        ),
      );
      unawaited(cubit.open());
      await _settle(tester);
      return cubit;
    }

    testWidgets('AC-L5 shows placeholders with the shape of the list while '
        'the first page comes', (tester) async {
      repository.gate = Completer();
      await pumpList(tester);
      await tester.pump(AppMotion.hold);

      expect(find.byType(SkeletonRow), findsWidgets);
      expect(find.byType(EntryRow), findsNothing);
      repository.gate!.complete();
    });

    testWidgets('AC-L2 shows each name readable, its number with four digits '
        'and its image', (tester) async {
      repository.all = [
        PokedexEntry(
          id: 25,
          name: 'mr-mime',
          spriteUrl: Uri.parse('https://sprites.test/25.png'),
          primaryType: null,
        ),
      ];

      await pumpList(tester);

      expect(find.text('MR MIME'), findsOneWidget);
      expect(find.text('#0025'), findsOneWidget);
      expect(
        repository.images,
        contains(Uri.parse('https://sprites.test/25.png')),
      );
      expect(
        find.descendant(
          of: find.byType(EntryRow),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    });

    testWidgets('AC-L13 shows a placeholder when an image does not exist, '
        'and the row still opens', (tester) async {
      repository.onLoadImage = (_) async => throw const NotFound();

      await pumpList(tester);
      await tester.tap(find.byType(EntryRow).first);

      expect(find.byType(SpritePlaceholder), findsWidgets);
      expect(selected.map((selection) => selection.$1.id), equals([1]));
    });

    testWidgets('AC-O4 shows the sprite that the repository keeps for each '
        'row while there is no connection', (tester) async {
      final saved = <Uri, Uint8List>{};
      repository.onLoadImage = (url) async =>
          saved.putIfAbsent(url, () => Uint8List.fromList(_pixel));
      monitor.statuses.add(ConnectionStatus.offline);

      await pumpList(tester);

      final row = find.byType(EntryRow).first;
      final image = tester.widget<Image>(
        find.descendant(of: row, matching: find.byType(Image)),
      );
      final sprite = Uri.parse('https://sprites.test/1.png');
      expect(repository.images, contains(sprite));
      expect((image.image as MemoryImage).bytes, same(saved[sprite]));
    });

    testWidgets('AC-O10 loads again a sprite that failed for lack of '
        'connection once the connection comes back', (tester) async {
      var connected = false;
      repository.onLoadImage = (_) async =>
          connected ? _pixel : throw const NoConnection();
      await pumpList(tester);
      monitor.statuses.add(ConnectionStatus.offline);
      final placeholders = find.byType(SpritePlaceholder).evaluate().length;

      connected = true;
      monitor.statuses.add(ConnectionStatus.online);
      await _settle(tester);

      expect(placeholders, greaterThan(0));
      expect(find.byType(SpritePlaceholder), findsNothing);
    });

    testWidgets('AC-O10 does not ask again for a sprite that does not exist '
        'when the connection comes back', (tester) async {
      repository.onLoadImage = (_) async => throw const NotFound();
      await pumpList(tester);
      monitor.statuses.add(ConnectionStatus.offline);
      final asked = repository.images.length;

      monitor.statuses.add(ConnectionStatus.online);
      await _settle(tester);

      expect(asked, greaterThan(0));
      expect(repository.images, hasLength(asked));
    });

    testWidgets('AC-O10 does not ask again for a sprite when the connection '
        'is lost, only when it comes back', (tester) async {
      repository.onLoadImage = (_) async => throw const NoConnection();
      await pumpList(tester);
      monitor.statuses.add(ConnectionStatus.online);
      final asked = repository.images.length;

      monitor.statuses.add(ConnectionStatus.offline);
      await _settle(tester);

      expect(asked, greaterThan(0));
      expect(repository.images, hasLength(asked));
    });

    testWidgets('AC-L6 shows a failure with its reason and a retry when the '
        'first page fails', (tester) async {
      repository.pageFailure = (_) => const ServerError();

      await pumpList(tester);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.motif, equals(StateMotifKind.failure));
      expect(block.title, equals(l10n.listFailureTitle));
      expect(block.body, equals(l10n.listFailureBody(l10n.failureServer)));
      expect(find.text(l10n.retry.toUpperCase()), findsOneWidget);
    });

    testWidgets('AC-L6 a tap on retry asks the Cubit once, however many '
        'times it is tapped', (tester) async {
      repository.pageFailure = (_) => const ServerError();
      final cubit = await pumpList(tester);
      repository.gate = Completer();

      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await tester.pump();
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pump();

      expect(cubit._retries, equals(1));
      expect(repository.ensuredPages, equals([0, 0]));
      expect(find.byType(StateBlock), findsOneWidget);
      repository.gate!.complete();
    });

    testWidgets('AC-M7 a retry that fails again shakes the block and gives '
        'haptic feedback', (tester) async {
      repository.pageFailure = (_) => const RequestTimeout();
      await pumpList(tester);

      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await _settle(tester);

      expect(tester.widget<StateBlock>(find.byType(StateBlock)).attempt, 1);
      expect(haptics, contains('HapticFeedbackType.heavyImpact'));
    });

    testWidgets('AC-L7 shows an empty state that explains itself when there '
        'is no connection and nothing saved', (tester) async {
      repository.pageFailure = (_) => const NoConnection();

      await pumpList(tester);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.motif, equals(StateMotifKind.empty));
      expect(block.title, equals(l10n.listEmptyTitle));
      expect(block.body, equals(l10n.listEmptyOffline));
      expect(find.text(l10n.retry.toUpperCase()), findsOneWidget);
    });

    testWidgets('AC-L7 does not promise to save data in the empty state '
        'without connection while the storage is temporary', (tester) async {
      repository.pageFailure = (_) => const NoConnection();

      await pumpList(tester, storage: StorageStatus.temporary);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.body, equals(l10n.listEmptyOfflineTemporary));
    });

    testWidgets('AC-U3 the failure and the empty state each draw a motif of '
        'their own', (tester) async {
      final motifs = <StateMotifKind>[];
      for (final failure in const [ServerError(), NoConnection()]) {
        repository.pageFailure = (_) => failure;
        await pumpList(tester);
        motifs.add(tester.widget<StateBlock>(find.byType(StateBlock)).motif);
      }

      expect(motifs, equals([StateMotifKind.failure, StateMotifKind.empty]));
    });

    testWidgets('AC-L7 shows the empty state when PokéAPI has no results', (
      tester,
    ) async {
      repository.all = [];

      await pumpList(tester);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.motif, equals(StateMotifKind.empty));
      expect(block.body, equals(l10n.listEmptyNoResults));
    });

    for (final (failure, title) in [
      (const ServerError(), l10n.listFailureTitle),
      (const NoConnection(), l10n.listEmptyTitle),
    ]) {
      testWidgets('AC-R9 the state of a first page that failed with '
          '${failure.runtimeType} is announced to screen readers', (
        tester,
      ) async {
        repository.pageFailure = (_) => failure;
        final handle = tester.ensureSemantics();

        await pumpList(tester);
        await tester.pump(AppMotion.longest);

        expect(
          _announced(tester.getSemantics(find.text(title.toUpperCase()))),
          isTrue,
        );
        handle.dispose();
      });
    }

    testWidgets('AC-L8 asks for the next page near the end and shows the '
        'foot while it comes', (tester) async {
      await pumpList(tester);
      final before = List.of(repository.ensuredPages);
      repository.gate = Completer();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await _settle(tester);

      expect(before, equals([0]));
      expect(repository.ensuredPages, equals([0, 1]));
      expect(
        find.text(l10n.loadingPage(21, 40, 45).toUpperCase()),
        findsOneWidget,
      );
      expect(
        tester.widget<ProgressRule>(find.byType(ProgressRule).last).busy,
        isTrue,
      );
      repository.gate!.complete();
    });

    testWidgets('AC-L9 nearing the end again while the next page comes asks '
        'for nothing more', (tester) async {
      await pumpList(tester);
      repository.gate = Completer();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await _settle(tester);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await _settle(tester);

      expect(repository.ensuredPages, equals([0, 1]));
      repository.gate!.complete();
    });

    testWidgets('AC-L12 asks for the next pages while the screen is not full', (
      tester,
    ) async {
      repository.all = _pokedex(65);

      await pumpList(tester, size: const Size(390, 2000));

      expect(repository.ensuredPages, containsAllInOrder([0, 1]));
    });

    testWidgets('AC-L11 shows the end of the list and asks for nothing more', (
      tester,
    ) async {
      await pumpList(tester, size: const Size(390, 5000));

      expect(repository.ensuredPages, equals([0, 1, 2]));
      expect(find.text(l10n.listEnd.toUpperCase()), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
    });

    testWidgets('AC-L10 keeps the entries and shows the reason with a retry '
        'at the foot when a later page fails', (tester) async {
      repository.pageFailure = (page) => page == 1 ? const ServerError() : null;
      await pumpList(tester);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await _settle(tester);

      expect(find.byType(EntryRow), findsWidgets);
      expect(
        find.text(l10n.nextPageFailed(l10n.failureServer).toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(l10n.retry.toUpperCase()), findsOneWidget);
    });

    testWidgets('AC-L10 a tap on the retry of the foot asks for the page that '
        'failed once', (tester) async {
      repository.pageFailure = (page) => page == 1 ? const ServerError() : null;
      await pumpList(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await _settle(tester);

      await tester.ensureVisible(find.text(l10n.retry.toUpperCase()));
      await tester.pump();
      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await _settle(tester);

      expect(repository.ensuredPages, equals([0, 1, 1]));
      expect(haptics, contains('HapticFeedbackType.heavyImpact'));
    });

    testWidgets('AC-O8 the foot asks for a connection when the saved pages '
        'end without one', (tester) async {
      repository.pageFailure = (page) =>
          page == 1 ? const NoConnection() : null;
      await pumpList(tester);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
      await _settle(tester);

      expect(
        find.text(l10n.nextPageNeedsConnection.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(l10n.retry.toUpperCase()), findsOneWidget);
    });

    testWidgets('AC-L14 the refresh button asks for the first page again and '
        'takes the list back to its start', (tester) async {
      await pumpList(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -30));
      await tester.pump(AppMotion.longest);
      final scrolled = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .pixels;

      await tester.tap(find.byType(AppIconButton));
      await _settle(tester);

      expect(scrolled, greaterThan(0));
      expect(repository.refreshes, equals(1));
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
        equals(0),
      );
    });

    testWidgets(
      'AC-L14 pulling the list down refreshes it, and arming the '
      'pull gives haptic feedback',
      variant: _mobile,
      (tester) async {
        await pumpList(tester);

        final pull = await tester.startGesture(
          tester.getCenter(find.byType(CustomScrollView)),
        );
        for (var step = 0; step < 10; step++) {
          await pull.moveBy(const Offset(0, 40));
          await tester.pump();
        }
        await pull.up();
        for (var frame = 0; frame < 4; frame++) {
          await tester.pump(AppMotion.standard.emphasis);
        }

        expect(repository.refreshes, equals(1));
        expect(haptics, contains('HapticFeedbackType.mediumImpact'));
      },
    );

    testWidgets(
      'AC-L14 has a refresh button, which refreshes, on every '
      'platform',
      variant: TargetPlatformVariant.all(),
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpList(tester);

        await tester.tap(find.bySemanticsLabel(l10n.refreshList));
        await _settle(tester);

        expect(repository.refreshes, equals(1));
        handle.dispose();
      },
    );

    testWidgets('AC-L14 the rule under the title sweeps and the button turns '
        'while the list refreshes', (tester) async {
      await pumpList(tester);
      repository.refreshGate = Completer();

      await tester.tap(find.byType(AppIconButton));
      await _settle(tester);
      final masthead = tester.widget<Masthead>(find.byType(Masthead));
      final button = tester.widget<AppIconButton>(find.byType(AppIconButton));
      repository.refreshGate!.complete();
      await _settle(tester);

      expect(masthead.busy, isTrue);
      expect(button.busy, isTrue);
      expect(tester.widget<Masthead>(find.byType(Masthead)).busy, isFalse);
    });

    testWidgets('AC-L14 says why a refresh failed and keeps the list', (
      tester,
    ) async {
      repository.refreshFailure = const NoConnection();
      await pumpList(tester);

      await tester.tap(find.byType(AppIconButton));
      await _settle(tester);

      expect(
        find.text(l10n.refreshFailed(l10n.failureNoConnection).toUpperCase()),
        findsOneWidget,
      );
      expect(find.byType(EntryRow), findsWidgets);
    });

    testWidgets('AC-L15 marks the opened rows with the color of their type '
        'and a sign that is not color, and counts them in the header', (
      tester,
    ) async {
      repository.all = _pokedex(
        45,
        opened: {1: PokemonType.grass, 4: PokemonType.fire},
      );

      await pumpList(tester);

      final rows = tester.widgetList<EntryRow>(find.byType(EntryRow)).toList();
      expect(rows[0].mark, equals(AppTypePalette.light[AppType.grass]));
      expect(
        rows[0].semanticLabel,
        equals(l10n.entryLabelSaved('Pokemon 1', 1)),
      );
      expect(rows[1].mark, isNull);
      expect(rows[1].semanticLabel, equals(l10n.entryLabel('Pokemon 2', 2)));
      expect(rows[3].mark, equals(AppTypePalette.light[AppType.fire]));
      expect(
        find.text(l10n.pokedexCounter(45, 2).toUpperCase()),
        findsOneWidget,
      );
    });

    testWidgets('AC-M2 a row tells where it was touched, which is where the '
        'color of its detail floods from', (tester) async {
      await pumpList(tester);
      final row = tester.getCenter(find.byType(EntryRow).at(1));

      await tester.tapAt(row);

      expect(selected.single.$1.id, equals(2));
      expect(selected.single.$2, equals(row));
    });

    testWidgets('AC-M7 a tap on a row gives haptic feedback', (tester) async {
      await pumpList(tester);

      await tester.tap(find.byType(EntryRow).first);

      expect(haptics, equals(['HapticFeedbackType.selectionClick']));
    });

    testWidgets('AC-M3 the rows of the first screenful enter one after '
        'another', (tester) async {
      await pumpList(tester, reducedMotion: false);

      final entrances = tester.widgetList<Entrance>(find.byType(Entrance));
      expect(entrances, hasLength(AppMotion.rowStaggerCap));
      expect(
        entrances.map((entrance) => entrance.delay),
        orderedEquals([
          for (var order = 0; order < AppMotion.rowStaggerCap; order++)
            AppMotion.standard.fast + AppMotion.standard.rowStagger * order,
        ]),
      );
      expect(
        entrances.map((entrance) => entrance.style),
        everyElement(EntranceStyle.slide),
      );
      await tester.pump(AppMotion.longest);
    });

    testWidgets('AC-M3 the rows that scrolling brings do not enter', (
      tester,
    ) async {
      await pumpList(tester, reducedMotion: false);
      await tester.pump(AppMotion.longest);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
      await tester.pump();

      final entered = tester.widgetList<Entrance>(find.byType(Entrance)).length;
      expect(entered, lessThanOrEqualTo(AppMotion.rowStaggerCap));
      expect(
        find.ancestor(of: find.text('#0012'), matching: find.byType(Entrance)),
        findsNothing,
      );
      await tester.pump(AppMotion.longest);
    });

    testWidgets('AC-M3 the rows that a page brings near the end enter one '
        'after another, without waiting', (tester) async {
      await pumpList(tester, reducedMotion: false);
      await tester.pump(AppMotion.longest);
      repository.gate = Completer();
      tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .jumpTo(1200);
      await tester.pump(AppMotion.longest);

      repository.gate!.complete();
      await _settle(tester);

      Duration delayOf(String number) => tester
          .widget<Entrance>(
            find.ancestor(
              of: find.text(number),
              matching: find.byType(Entrance),
            ),
          )
          .delay;
      expect(delayOf('#0021'), equals(Duration.zero));
      expect(delayOf('#0022'), equals(AppMotion.standard.rowStagger));
      await tester.pump(AppMotion.longest);
    });

    testWidgets('AC-M5 under reduced motion the rows do not enter', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.byType(Entrance), findsNothing);
      expect(find.byType(EntryRow), findsWidgets);
    });

    testWidgets('AC-R8 the rows are labelled and 48 high or more, and nothing '
        'overflows with the text at 200 %', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpList(tester, textScale: 2);

      expect(tester.takeException(), isNull);
      final rows = find.byType(EntryRow);
      for (var index = 0; index < rows.evaluate().length; index++) {
        expect(
          tester.getSize(rows.at(index)).height,
          greaterThanOrEqualTo(AppSizes.touchTarget),
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('AC-R8 nothing overflows on a phone on its side, where the '
        'list takes its compact sizes', (tester) async {
      await pumpList(tester, size: const Size(844, 390));

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(EntryRow).first).height,
        inInclusiveRange(
          AppMetrics.compact.rowHeight,
          AppMetrics.regular.rowHeight - AppSizes.hairline,
        ),
      );
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('AC-I1 shows its texts in ${locale.languageCode}', (
        tester,
      ) async {
        final texts = lookupAppLocalizations(locale);
        repository.pageFailure = (_) => const ServerError();

        await pumpList(tester, locale: locale);

        expect(find.text(texts.appTitle.toUpperCase()), findsOneWidget);
        expect(
          find.text(texts.pokedexCounterUnknown.toUpperCase()),
          findsOneWidget,
        );
        expect(find.text(texts.retry.toUpperCase()), findsOneWidget);
      });
    }
  });
}

/// Lets the requests of the fakes answer and the screen draw what they
/// bring, a few frames over.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 5; frame++) {
    await tester.pump(Duration.zero);
  }
}

/// Whether [node] is in a live region, which screen readers announce when
/// it appears.
bool _announced(SemanticsNode node) {
  for (SemanticsNode? at = node; at != null; at = at.parent) {
    if (isSemantics(isLiveRegion: true).matches(at, {})) return true;
  }
  return false;
}
