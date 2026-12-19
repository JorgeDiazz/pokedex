import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';

import '../../helpers/screen_checks.dart';

void main() {
  setUpAll(loadAppFonts);

  group(PokemonDetailView, () {
    for (final MapEntry(key: name, value: (state, :radar))
        in pokemonDetailViewStates.entries) {
      // Only a detail on its way, or loaded, has a poster with an artwork.
      if (state is! PokemonDetailLoaded && state is! PokemonDetailLoading) {
        continue;
      }
      for (final (screen, size) in screens) {
        for (final textScale in [1.0, 2.0]) {
          testWidgets('AC-R8 the detail in the state $name, on $screen, with '
              'the text at ${(textScale * 100).round()} %, draws no text '
              'and no control on its artwork', (tester) async {
            final localizations = previewLocalizations();
            tester.view
              ..physicalSize = size
              ..devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light,
                locale: localizations.locale,
                localizationsDelegates: localizations.localizationsDelegates,
                supportedLocales: localizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
                home: pokemonDetailViewScreen(state, size: size, radar: radar),
              ),
            );
            await tester.pump(AppMotion.hold);
            await tester.pump(AppMotion.longest);

            expect(find.byType(PosterArt), findsOneWidget);
            expect(textsAndControlsOnArtwork(tester), isEmpty);
          });
        }
      }
    }
  });

  group('textsAndControlsOnArtwork', () {
    const poster = Size(300, 400);
    final art = Poster.artRect(poster, landscape: true);

    /// A landscape poster with [over] painted on top of it and [under]
    /// under it.
    Widget subject({Widget? under, Widget? over}) => MaterialApp(
      theme: AppTheme.light,
      home: Material(
        child: Stack(
          children: [
            ?under,
            Positioned(
              left: 0,
              top: 0,
              width: poster.width,
              height: poster.height,
              child: const Poster(
                number: '#0006',
                ghost: '0006',
                name: 'Charizard',
                landscape: true,
              ),
            ),
            ?over,
          ],
        ),
      ),
    );

    testWidgets('AC-R8 finds a text written over the artwork', (tester) async {
      await tester.pumpWidget(
        subject(
          over: Positioned(
            left: art.right - AppSpacing.s8,
            top: art.center.dy,
            child: const Text('ALTURA'),
          ),
        ),
      );
      await tester.pump(AppMotion.longest);

      expect(
        textsAndControlsOnArtwork(tester),
        equals(['"ALTURA" touches the artwork']),
      );
    });

    testWidgets('AC-R8 finds a 48 px control that the artwork covers away '
        'from its label', (tester) async {
      await tester.pumpWidget(
        subject(
          under: Positioned(
            left: art.right - AppSizes.touchTarget / 2,
            top: art.center.dy,
            width: AppSizes.touchTarget * 4,
            height: AppSizes.touchTarget,
            child: Pressable(
              semanticLabel: 'Barras',
              onPressed: () {},
              builder: (context, states) => const Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text('BARRAS'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(AppMotion.longest);

      expect(
        textsAndControlsOnArtwork(tester),
        equals(['the control "Barras" touches the artwork']),
      );
    });

    testWidgets('leaves out the number and the name of the poster, which '
        'are part of its design', (tester) async {
      await tester.pumpWidget(subject());
      await tester.pump(AppMotion.longest);

      expect(find.byType(PosterArt), findsOneWidget);
      expect(textsAndControlsOnArtwork(tester), isEmpty);
    });
  });
}
