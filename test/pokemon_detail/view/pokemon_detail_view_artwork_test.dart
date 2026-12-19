import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../helpers/screen_checks.dart';

/// A PNG of one transparent pixel: every image of the detail loads, so its
/// artwork is drawn where the poster puts it.
final _pixel = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _Images implements PokemonRepository {
  const new();

  @override
  Future<Uint8List> loadImage(Uri url) async => _pixel;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Online implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

/// The Cubit of a detail, fixed in one state.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _SeededCubit extends PokemonDetailCubit {
  new(PokemonDetailState state)
    : super(
        id: state.id,
        entry: state.entry,
        repository: const _Images(),
        connectionMonitor: const _Online(),
      ) {
    emit(state);
  }
}

/// The boxes where the posters on screen draw their artwork: the sprite and
/// the official artwork, as they are laid out and painted.
List<(RenderBox, Rect)> drawnArtwork(WidgetTester tester) => [
  for (final image
      in find
          .descendant(of: find.byType(Poster), matching: find.byType(Image))
          .evaluate())
    if (image.renderObject case final RenderBox box) (box, _globalRect(box)),
];

/// One line per text or control on screen that a poster paints its artwork
/// over: painted before the artwork, under its drawn box (AC-R8).
///
/// What the poster itself draws under its artwork, like the giant number,
/// is decoration, and what is painted after the artwork, like the way back
/// on the bar, is over it: neither counts. A text counts by the glyphs it
/// draws and a control by its whole box, so a control covered away from its
/// label counts too.
List<String> coveredByArtwork(WidgetTester tester) {
  final order = <RenderObject, int>{};
  void visit(RenderObject object) {
    order[object] = order.length;
    object.visitChildren(visit);
  }

  tester.binding.renderViews.forEach(visit);
  final candidates = [
    for (final element in find.byType(RichText).evaluate())
      if (element.renderObject case final RenderParagraph paragraph)
        ('"${paragraph.text.toPlainText()}"', element, _glyphs(paragraph)),
    for (final element in find.byType(Pressable).evaluate())
      if (element.renderObject case final RenderBox box)
        (
          'the control "${(element.widget as Pressable).semanticLabel}"',
          element,
          _globalRect(box),
        ),
  ];
  return [
    for (final (art, drawn) in drawnArtwork(tester))
      for (final (name, element, rect) in candidates)
        if (element.findAncestorWidgetOfExactType<Poster>() == null &&
            order[element.renderObject]! < order[art]! &&
            rect.deflate(0.5).overlaps(drawn))
          '$name is under the artwork',
  ];
}

Rect _globalRect(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

/// The box of the glyphs that [paragraph] draws, which can be much smaller
/// than its own box.
Rect _glyphs(RenderParagraph paragraph) {
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    ),
  );
  if (boxes.isEmpty) return Rect.zero;
  return MatrixUtils.transformRect(
    paragraph.getTransformTo(null),
    boxes
        .map((box) => box.toRect())
        .reduce((all, box) => all.expandToInclude(box)),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group(PokemonDetailView, () {
    Future<void> pumpDetail(
      WidgetTester tester,
      PokemonDetailState state, {
      required Size size,
      required bool radar,
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: BlocProvider<PokemonDetailCubit>(
            create: (_) => _SeededCubit(state),
            child: MultiRepositoryProvider(
              providers: [
                RepositoryProvider<PokemonRepository>.value(
                  value: const _Images(),
                ),
                RepositoryProvider<ConnectionMonitor>.value(
                  value: const _Online(),
                ),
              ],
              child: PokemonDetailView(onBack: () {}, radar: radar),
            ),
          ),
        ),
      );
      await tester.pump(AppMotion.hold);
      await tester.pump(AppMotion.longest);
    }

    for (final MapEntry(key: name, value: (state, :radar))
        in pokemonDetailViewStates.entries) {
      // Only a detail on its way from its row, or loaded, has a poster
      // with an artwork.
      if (state is! PokemonDetailLoaded &&
          (state is! PokemonDetailLoading || state.entry == null)) {
        continue;
      }
      for (final (screen, size) in screens) {
        for (final textScale in [1.0, 2.0]) {
          testWidgets('AC-R8 the artwork of the detail in the state $name, on '
              '$screen, with the text at ${(textScale * 100).round()} %, '
              'covers no text and no control', (tester) async {
            await pumpDetail(
              tester,
              state,
              size: size,
              radar: radar,
              textScale: textScale,
            );

            expect(drawnArtwork(tester), isNotEmpty);
            expect(coveredByArtwork(tester), isEmpty);
          });
        }
      }
    }

    for (final textScale in [1.0, 2.0]) {
      testWidgets('AC-R8 the data of the compact detail starts past the drawn '
          'artwork, with the text at ${(textScale * 100).round()} %', (
        tester,
      ) async {
        final (state, :radar) = pokemonDetailViewStates['detail_radar']!;
        await pumpDetail(
          tester,
          state,
          size: const Size(844, 390),
          radar: radar,
          textScale: textScale,
        );
        bool inData(Element element) =>
            element.findAncestorWidgetOfExactType<Poster>() == null &&
            element.findAncestorWidgetOfExactType<PosterBar>() == null;

        final artworkEnd = [
          for (final (_, drawn) in drawnArtwork(tester)) drawn.right,
        ].reduce(math.max);
        final data = [
          for (final element in find.byType(RichText).evaluate())
            if (element.renderObject case final RenderParagraph paragraph
                when inData(element))
              ('"${paragraph.text.toPlainText()}"', _glyphs(paragraph).left),
          for (final element in find.byType(Pressable).evaluate())
            if (inData(element) && element.renderObject is RenderBox)
              (
                'the control "${(element.widget as Pressable).semanticLabel}"',
                _globalRect(element.renderObject! as RenderBox).left,
              ),
        ];

        expect(data, isNotEmpty);
        expect(
          [
            for (final (name, start) in data)
              if (start < artworkEnd) '$name starts at $start',
          ],
          isEmpty,
          reason: 'the artwork ends at $artworkEnd',
        );
      });
    }
  });

  group('coveredByArtwork', () {
    const poster = Size(300, 400);
    final art = Poster.artRect(poster, landscape: true);

    Widget posterWith(Widget control, {required bool controlFirst}) {
      final placed = Positioned(
        // A 48 px control whose label sits away from the artwork: only the
        // start of its box is under it.
        left: art.right - AppSizes.touchTarget / 2,
        top: art.center.dy - AppSizes.touchTarget / 2,
        width: AppSizes.touchTarget * 3,
        height: AppSizes.touchTarget,
        child: control,
      );
      final drawn = Positioned(
        left: 0,
        top: 0,
        width: poster.width,
        height: poster.height,
        child: Poster(
          number: '#0006',
          ghost: '0006',
          sprite: Image.memory(_pixel),
          landscape: true,
        ),
      );
      return MaterialApp(
        theme: AppTheme.light,
        home: Material(
          child: Stack(
            children: controlFirst ? [placed, drawn] : [drawn, placed],
          ),
        ),
      );
    }

    final control = Pressable(
      semanticLabel: 'Barras',
      onPressed: () {},
      builder: (context, states) => const Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text('BARRAS'),
      ),
    );

    testWidgets('finds a 48 px control that the artwork covers away from '
        'its label', (tester) async {
      await tester.pumpWidget(posterWith(control, controlFirst: true));
      await tester.pump(AppMotion.longest);

      expect(
        coveredByArtwork(tester),
        equals(['the control "Barras" is under the artwork']),
      );
    });

    testWidgets('leaves out a control painted over the artwork', (
      tester,
    ) async {
      await tester.pumpWidget(posterWith(control, controlFirst: false));
      await tester.pump(AppMotion.longest);

      expect(drawnArtwork(tester), isNotEmpty);
      expect(coveredByArtwork(tester), isEmpty);
    });
  });
}
