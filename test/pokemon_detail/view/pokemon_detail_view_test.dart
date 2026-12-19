import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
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

class _FakeConnectionMonitor implements ConnectionMonitor {
  final statuses = StreamController<ConnectionStatus>.broadcast(sync: true);

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

/// A repository with one detail: saved once its request answers.
class _FakePokemonRepository implements PokemonRepository {
  /// The detail that is saved, if any.
  PokemonDetail? saved;

  /// The detail that the request of a detail brings.
  PokemonDetail answer = _charizard;

  /// How the request of a detail fails, or `null` when it answers.
  PokedexFailure? failure;

  /// While set, the request of a detail waits for it.
  Completer<void>? gate;

  /// How many details were asked for.
  int requests = 0;

  /// The images asked for, in the order of the calls.
  final images = <Uri>[];

  /// What the request of an image does.
  Future<Uint8List> Function(Uri url) onLoadImage = (_) async => _pixel;

  late final StreamController<PokemonDetail?> _details =
      StreamController.broadcast(
        sync: true,
        onListen: () => _details.add(saved),
      );

  @override
  Stream<PokemonDetail?> watchPokemon(int id) => _details.stream;

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) async {
    requests++;
    await gate?.future;
    if (failure case final failure?) throw failure;
    saved = answer;
    _details.add(saved);
  }

  @override
  Future<Uint8List> loadImage(Uri url) {
    images.add(url);
    return onLoadImage(url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The Cubit of the detail, counting the retries that the screen asks for.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _CountingPokemonDetailCubit extends PokemonDetailCubit {
  new({
    required super.id,
    required super.repository,
    required super.connectionMonitor,
    super.entry,
  });

  /// How many retries the screen asked for.
  int _retries = 0;

  @override
  Future<void> retry() {
    _retries++;
    return super.retry();
  }
}

final Uri _sprite = Uri.parse('https://sprites.test/6.png');
final Uri _artwork = Uri.parse('https://artwork.test/6.png');

final _charizard = PokemonDetail(
  id: 6,
  name: 'charizard',
  spriteUrl: _sprite,
  artworkUrl: _artwork,
  types: const [PokemonType.fire, PokemonType.flying],
  heightMeters: 1.7,
  weightKilograms: 90.5,
  abilities: const [
    PokemonAbility(name: 'blaze', isHidden: false),
    PokemonAbility(name: 'solar-power', isHidden: true),
  ],
  stats: const PokemonStats(
    hp: 78,
    attack: 84,
    defense: 78,
    specialAttack: 109,
    specialDefense: 85,
    speed: 100,
  ),
);

/// A Pokémon whose speed goes past the outer ring of the radar.
final PokemonDetail _fast = PokemonDetail(
  id: 6,
  name: 'charizard',
  spriteUrl: _sprite,
  artworkUrl: _artwork,
  types: const [PokemonType.fire],
  heightMeters: 1.7,
  weightKilograms: 90.5,
  abilities: const [PokemonAbility(name: 'blaze', isHidden: false)],
  stats: const PokemonStats(
    hp: 78,
    attack: 84,
    defense: 78,
    specialAttack: 109,
    specialDefense: 85,
    speed: 160,
  ),
);

final _entry = PokedexEntry(
  id: 6,
  name: 'charizard',
  spriteUrl: _sprite,
  types: const [],
);

const _phone = Size(390, 844);
const _english = Locale('en');

void main() {
  group(PokemonDetailView, () {
    late _FakePokemonRepository repository;
    late _FakeConnectionMonitor monitor;
    late List<String?> haptics;
    late int backs;
    final l10n = lookupAppLocalizations(_english);

    setUp(() {
      repository = _FakePokemonRepository();
      monitor = _FakeConnectionMonitor();
      haptics = [];
      backs = 0;
    });

    /// Pumps the detail of Charizard over a real Cubit and opens it.
    Future<_CountingPokemonDetailCubit> pumpDetail(
      WidgetTester tester, {
      PokedexEntry? entry,
      Size size = _phone,
      Locale locale = _english,
      bool reducedMotion = true,
      double textScale = 1,
      Offset? tapPosition,
      bool openFirst = false,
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
      final cubit = _CountingPokemonDetailCubit(
        id: 6,
        repository: repository,
        connectionMonitor: monitor,
        entry: entry,
      );
      addTearDown(cubit.close);
      if (openFirst) await cubit.open();
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<PokemonRepository>.value(value: repository),
            RepositoryProvider<ConnectionMonitor>.value(value: monitor),
            RepositoryProvider<StorageStatus>.value(value: storage),
          ],
          child: BlocProvider<PokemonDetailCubit>.value(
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
              home: PokemonDetailView(
                onBack: () => backs++,
                tapPosition: tapPosition,
              ),
            ),
          ),
        ),
      );
      if (!openFirst) unawaited(cubit.open());
      await _settle(tester);
      return cubit;
    }

    Poster poster(WidgetTester tester) =>
        tester.widget<Poster>(find.byType(Poster));

    testWidgets('AC-D7 shows the number from the first instant, and the name '
        'and the sprite of the row it was opened from', (tester) async {
      repository.gate = Completer();

      await pumpDetail(tester, entry: _entry);

      expect(poster(tester).number, equals('#0006'));
      expect(poster(tester).name, equals('Charizard'));
      expect(poster(tester).sprite, isA<Image>());
      expect(repository.images, equals([_sprite]));
      repository.gate!.complete();
    });

    testWidgets('AC-D7 on a direct link shows only the number until the '
        'detail arrives', (tester) async {
      repository.gate = Completer();
      await pumpDetail(tester);
      final before = poster(tester);

      repository.gate!.complete();
      await _settle(tester);

      expect(before.number, equals('#0006'));
      expect(before.name, isNull);
      expect(before.sprite, isNull);
      expect(poster(tester).name, equals('Charizard'));
      expect(poster(tester).sprite, isA<Image>());
    });

    testWidgets('AC-D2 shows placeholders of the data while the detail '
        'comes', (tester) async {
      repository.gate = Completer();

      await pumpDetail(tester, entry: _entry);
      await tester.pump(AppMotion.hold);

      expect(find.byType(Skeleton), findsWidgets);
      expect(find.byType(LoadingLabel), findsOneWidget);
      expect(find.byType(TypeChip), findsNothing);
      repository.gate!.complete();
    });

    testWidgets('AC-D2 the placeholders of the stats take the whole width of '
        'the data, as the bars they stand for', (tester) async {
      repository.gate = Completer();

      await pumpDetail(tester, entry: _entry);
      await tester.pump(AppMotion.hold);

      final skeletons = find.byType(Skeleton);
      final widths = [
        for (var index = 0; index < skeletons.evaluate().length; index++)
          tester.getSize(skeletons.at(index)).width,
      ];
      expect(widths, hasLength(greaterThan(6)));
      expect(
        widths.skip(widths.length - 6),
        everyElement(equals(_phone.width - AppSpacing.gutter * 2)),
      );
      repository.gate!.complete();
    });

    testWidgets('AC-D1 shows the name, number, artwork, types, height in '
        'meters, weight in kilograms, abilities and the six stats', (
      tester,
    ) async {
      await pumpDetail(tester);

      expect(poster(tester).name, equals('Charizard'));
      expect(poster(tester).number, equals('#0006'));
      expect(poster(tester).artwork, isA<Image>());
      expect(
        poster(tester).artworkSemanticLabel,
        equals(l10n.artworkLabel('Charizard')),
      );
      expect(repository.images, containsAll([_sprite, _artwork]));
      expect(
        tester.widgetList<TypeChip>(find.byType(TypeChip)).map((c) => c.label),
        equals([l10n.typeFire, l10n.typeFlying]),
      );
      expect(find.text('1.7 ${l10n.metersUnit}'), findsOneWidget);
      expect(find.text('90.5 ${l10n.kilogramsUnit}'), findsOneWidget);
      expect(find.text('Blaze'), findsOneWidget);
      expect(find.text('Solar Power'), findsOneWidget);
      expect(
        tester.widgetList<StatBar>(find.byType(StatBar)).map((b) => b.value),
        equals([78, 84, 78, 109, 85, 100]),
      );
    });

    testWidgets('AC-I2 shows the types, the stats and the measures in the '
        'language of the system', (tester) async {
      final spanish = lookupAppLocalizations(const Locale('es'));

      await pumpDetail(tester, locale: const Locale('es'));

      expect(
        tester.widgetList<TypeChip>(find.byType(TypeChip)).map((c) => c.label),
        equals(['Fuego', 'Volador']),
      );
      expect(
        tester.widgetList<StatBar>(find.byType(StatBar)).map((b) => b.label),
        equals([
          spanish.statHp,
          spanish.statAttack,
          spanish.statDefense,
          spanish.statSpecialAttack,
          spanish.statSpecialDefense,
          spanish.statSpeed,
        ]),
      );
      expect(find.text('1,7 m'), findsOneWidget);
      expect(find.text('Solar Power'), findsOneWidget);
    });

    testWidgets('AC-D6 shows the stats as bars with every value, and their '
        'total, by default', (tester) async {
      await pumpDetail(tester);

      expect(find.byType(StatBar), findsNWidgets(6));
      expect(find.byType(StatRadar), findsNothing);
      expect(tester.widget<StatTotal>(find.byType(StatTotal)).value, 534);
    });

    testWidgets('AC-D6 the switch turns the stats into a radar of six axes', (
      tester,
    ) async {
      await pumpDetail(tester);

      await tester.ensureVisible(find.text(l10n.statsRadar.toUpperCase()));
      await tester.tap(find.text(l10n.statsRadar.toUpperCase()));
      await _settle(tester);

      final radar = tester.widget<StatRadar>(find.byType(StatRadar));
      expect(find.byType(StatBar), findsNothing);
      expect(
        radar.axes.map((axis) => axis.value),
        equals([78, 84, 78, 100, 85, 109]),
      );
      expect(radar.infoLabel, equals(l10n.radarInfo));
      expect(
        radar.ringLabels,
        equals([
          l10n.radarInnerRing,
          l10n.radarMiddleRing,
          l10n.radarOuterRing,
        ]),
      );
      expect(tester.widget<StatTotal>(find.byType(StatTotal)).value, 534);
    });

    testWidgets('AC-D6 the info button explains the scale of the radar and '
        'closes with Escape', (tester) async {
      await pumpDetail(tester);
      await tester.ensureVisible(find.text(l10n.statsRadar.toUpperCase()));
      await tester.tap(find.text(l10n.statsRadar.toUpperCase()));
      await _settle(tester);

      await tester.ensureVisible(find.byType(InfoTip));
      await tester.tap(find.byType(InfoTip));
      await tester.pumpAndSettle();
      final opened = find.text(l10n.radarScaleTitle.toUpperCase());
      final shown = opened.evaluate().length;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(shown, equals(1));
      expect(opened, findsNothing);
    });

    testWidgets('AC-D6 on a phone the switch fills the width and shares it '
        'between its options', (tester) async {
      await pumpDetail(tester);

      final segmented = find.byWidgetPredicate(
        (widget) => widget is SegmentedSwitch && widget.expand,
      );
      expect(segmented, findsOneWidget);
    });

    testWidgets('AC-D6 tells screen readers each stat out of its full scale, '
        'and each axis of the radar past its scale', (tester) async {
      repository.answer = _fast;
      final handle = tester.ensureSemantics();
      await pumpDetail(tester);
      final bars = tester
          .widgetList<StatBar>(find.byType(StatBar))
          .map((bar) => bar.semanticLabel)
          .toList();

      await tester.ensureVisible(find.text(l10n.statsRadar.toUpperCase()));
      await tester.tap(find.text(l10n.statsRadar.toUpperCase()));
      await _settle(tester);
      final axes = tester
          .widget<StatRadar>(find.byType(StatRadar))
          .axes
          .map((axis) => axis.semanticLabel);

      expect(bars.first, equals(l10n.statBarLabel(l10n.statHp, 78, 255)));
      expect(bars.last, equals(l10n.statBarLabel(l10n.statSpeed, 160, 255)));
      expect(axes.first, equals(l10n.radarAxisLabel(l10n.statHp, 78)));
      expect(axes, contains(l10n.radarAxisOverLabel(l10n.statSpeed, 160)));
      handle.dispose();
    });

    testWidgets('AC-M2 a detail that is already loaded when it shows takes its '
        'color only once the point that was touched is known', (tester) async {
      const touch = Offset(120, 300);
      repository.saved = _charizard;
      final shown = <Poster>[];

      final cubit = PokemonDetailCubit(
        id: 6,
        repository: repository,
        connectionMonitor: monitor,
      );
      addTearDown(cubit.close);
      await cubit.open();
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<PokemonRepository>.value(value: repository),
            RepositoryProvider<ConnectionMonitor>.value(value: monitor),
          ],
          child: BlocProvider<PokemonDetailCubit>.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const PokemonDetailView(
                onBack: _noBack,
                tapPosition: touch,
              ),
            ),
          ),
        ),
      );
      shown.add(poster(tester));
      await _settle(tester);
      shown.add(poster(tester));

      expect(
        shown.where((poster) => poster.primary != null),
        everyElement(
          isA<Poster>().having(
            (poster) => poster.floodOrigin,
            'floodOrigin',
            isNotNull,
          ),
        ),
      );
      expect(shown.last.primary, isNotNull);
    });

    testWidgets('AC-M2 the giant number follows the scroll at half its speed', (
      tester,
    ) async {
      await pumpDetail(tester, reducedMotion: false);

      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(100);
      await tester.pump();

      expect(poster(tester).ghostShift, equals(const Offset(0, 50)));
      await tester.pump(AppMotion.longest);
    });

    testWidgets('AC-M5 under reduced motion the giant number stays where it '
        'is', (tester) async {
      await pumpDetail(tester);

      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(100);
      await tester.pump();

      expect(poster(tester).ghostShift, equals(Offset.zero));
    });

    testWidgets('AC-D3 a Pokémon that does not exist has its own state, with '
        'a link back to the list', (tester) async {
      repository.failure = const NotFound();
      await pumpDetail(tester);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      await tester.tap(find.text(l10n.backToList.toUpperCase()));

      expect(block.motif, equals(StateMotifKind.notFound));
      expect(block.motifText, equals('#0006'));
      expect(block.title, equals(l10n.notFoundTitle));
      expect(backs, equals(1));
    });

    testWidgets('AC-U3 not found, without connection and failed each draw a '
        'motif of their own', (tester) async {
      final motifs = <StateMotifKind>[];
      for (final failure in const [NotFound(), NoConnection(), ServerError()]) {
        repository.failure = failure;
        await pumpDetail(tester);
        motifs.add(tester.widget<StateBlock>(find.byType(StateBlock)).motif);
      }

      expect(
        motifs,
        equals([
          StateMotifKind.notFound,
          StateMotifKind.offline,
          StateMotifKind.failure,
        ]),
      );
    });

    testWidgets('AC-D2 a detail that fails shows the reason and a retry, '
        'which asks once', (tester) async {
      repository.failure = const ServerError();
      final cubit = await pumpDetail(tester);
      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      repository.gate = Completer();

      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await tester.pump();
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pump();

      expect(block.motif, equals(StateMotifKind.failure));
      expect(block.title, equals(l10n.detailFailureTitle));
      expect(block.body, equals(l10n.failureServer));
      expect(cubit._retries, equals(1));
      expect(repository.requests, equals(2));
      expect(find.byType(StateBlock), findsOneWidget);
      repository.gate!.complete();
    });

    testWidgets('AC-M7 a retry that fails again shakes the block and gives '
        'haptic feedback', (tester) async {
      repository.failure = const RequestTimeout();
      await pumpDetail(tester);

      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await _settle(tester);

      expect(tester.widget<StateBlock>(find.byType(StateBlock)).attempt, 1);
      expect(haptics, equals(['HapticFeedbackType.heavyImpact']));
    });

    testWidgets('AC-O3 a detail that is not saved, without connection, has '
        'its own state, with the silhouette of its sprite and a retry', (
      tester,
    ) async {
      repository.failure = const NoConnection();
      await pumpDetail(tester, entry: _entry);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      repository.failure = null;
      await tester.tap(find.text(l10n.retry.toUpperCase()));
      await _settle(tester);

      expect(block.motif, equals(StateMotifKind.offline));
      expect(block.title, equals(l10n.detailOfflineTitle));
      expect(block.body, equals(l10n.detailOfflineBody('Charizard')));
      expect(
        find.descendant(
          of: find.byType(StateBlock),
          matching: find.byType(Silhouette),
        ),
        findsNothing,
        reason: 'the block made way for the detail',
      );
      expect(find.byType(Poster), findsOneWidget);
    });

    testWidgets('AC-O3 the offline state does not promise saved details '
        'while the storage is temporary', (tester) async {
      repository.failure = const NoConnection();

      await pumpDetail(tester, entry: _entry, storage: StorageStatus.temporary);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.body, equals(l10n.detailOfflineBodyTemporary('Charizard')));
    });

    testWidgets('AC-O3 the offline state of an unknown Pokémon does not '
        'promise saved details while the storage is temporary', (tester) async {
      repository.failure = const NoConnection();

      await pumpDetail(tester, storage: StorageStatus.temporary);

      final block = tester.widget<StateBlock>(find.byType(StateBlock));
      expect(block.body, equals(l10n.detailOfflineBodyTemporaryUnknown));
    });

    testWidgets('AC-O3 the offline state draws the silhouette of a sprite '
        'that is saved', (tester) async {
      repository.failure = const NoConnection();

      await pumpDetail(tester, entry: _entry);

      expect(find.byType(Silhouette), findsOneWidget);
    });

    for (final (failure, title) in [
      (const NotFound(), l10n.notFoundTitle),
      (const NoConnection(), l10n.detailOfflineTitle),
      (const ServerError(), l10n.detailFailureTitle),
    ]) {
      testWidgets('AC-R9 the state of a detail that failed with '
          '${failure.runtimeType} is announced to screen readers', (
        tester,
      ) async {
        repository.failure = failure;
        final handle = tester.ensureSemantics();

        await pumpDetail(tester);
        await tester.pump(AppMotion.longest);

        expect(
          _announced(tester.getSemantics(find.text(title.toUpperCase()))),
          isTrue,
        );
        handle.dispose();
      });
    }

    testWidgets('AC-O10 loads again an artwork that failed for lack of '
        'connection once the connection comes back', (tester) async {
      var connected = false;
      repository.onLoadImage = (_) async =>
          connected ? _pixel : throw const NoConnection();
      await pumpDetail(tester);
      final before = poster(tester).artwork;
      monitor.statuses.add(ConnectionStatus.offline);

      connected = true;
      monitor.statuses.add(ConnectionStatus.online);
      await _settle(tester);

      expect(before, isNull);
      expect(poster(tester).artwork, isA<Image>());
    });

    testWidgets('AC-O10 does not ask again for an image that failed for '
        'another reason than the connection when the connection comes back', (
      tester,
    ) async {
      repository.onLoadImage = (_) async => throw const ServerError();
      await pumpDetail(tester, entry: _entry);
      monitor.statuses.add(ConnectionStatus.offline);
      final asked = List.of(repository.images);

      monitor.statuses.add(ConnectionStatus.online);
      await _settle(tester);

      expect(asked, containsAll([_sprite, _artwork]));
      expect(repository.images, equals(asked));
    });

    testWidgets('AC-L13 shows a placeholder when the sprite does not exist', (
      tester,
    ) async {
      repository.onLoadImage = (url) async =>
          url == _sprite ? throw const NotFound() : _pixel;

      await pumpDetail(tester, entry: _entry);

      expect(poster(tester).sprite, isA<SpritePlaceholder>());
      expect(poster(tester).artwork, isA<Image>());
    });

    testWidgets('AC-M2 the color of the types floods the poster from the '
        'point that was touched', (tester) async {
      const touch = Offset(120, 300);

      await pumpDetail(tester, entry: _entry, tapPosition: touch);

      final shown = poster(tester);
      final origin = tester
          .renderObject<RenderBox>(find.byType(Poster))
          .globalToLocal(touch);
      expect(shown.primary, equals(AppTypePalette.light[AppType.fire]));
      expect(shown.secondary, equals(AppTypePalette.light[AppType.flying]));
      expect(shown.floodOrigin, equals(origin));
    });

    testWidgets('AC-M2 the stats count up to their value while they draw', (
      tester,
    ) async {
      await pumpDetail(tester, reducedMotion: false);
      final total = find.descendant(
        of: find.descendant(
          of: find.byType(StatTotal),
          matching: find.byType(CountUp),
        ),
        matching: find.byType(Text),
      );
      final first = tester.widget<Text>(total).data;

      await tester.pump(AppMotion.longest);

      expect(first, equals('0'));
      expect(tester.widget<Text>(total).data, equals('534'));
    });

    testWidgets('AC-M5 under reduced motion the stats are at their value '
        'at once and the rest comes to rest in fades of 150 ms', (
      tester,
    ) async {
      await pumpDetail(tester);
      final total = find.descendant(
        of: find.descendant(
          of: find.byType(StatTotal),
          matching: find.byType(CountUp),
        ),
        matching: find.byType(Text),
      );
      final first = tester.widget<Text>(total).data;

      // The color comes one frame after the poster is laid out, so the last
      // fade starts a frame late.
      await tester.pump(AppMotion.lessMotion.quick);
      await tester.pump(AppMotion.lessMotion.quick);

      expect(first, equals('534'));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('AC-R8 nothing overflows with the text at 200 %, and what '
        'can be pressed is 48 or more and labelled', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpDetail(tester, textScale: 2);
      await tester.pump(AppMotion.longest);

      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('AC-R8 on a phone on its side the poster goes to the side and '
        'the detail takes its compact sizes without overflowing', (
      tester,
    ) async {
      await pumpDetail(tester, size: const Size(844, 390));
      await tester.pump(AppMotion.longest);

      expect(tester.takeException(), isNull);
      expect(poster(tester).landscape, isTrue);
      expect(
        tester.widget<TypeChip>(find.byType(TypeChip).first).label,
        equals(l10n.typeFire),
      );
      expect(
        tester.getSize(find.byType(TypeChip).first).height,
        equals(AppMetrics.compact.chipHeight),
      );
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('AC-I1 shows its texts in ${locale.languageCode}', (
        tester,
      ) async {
        final texts = lookupAppLocalizations(locale);

        final handle = tester.ensureSemantics();

        await pumpDetail(tester, locale: locale);

        expect(find.text(texts.typesLabel.toUpperCase()), findsOneWidget);
        expect(find.text(texts.statsLabel.toUpperCase()), findsOneWidget);
        expect(find.bySemanticsLabel(texts.backToList), findsOneWidget);
        handle.dispose();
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

void _noBack() {}
