import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/previews/pokedex_page_preview.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';

final _annotated = RegExp(
  r'^@ThemedPreview\([^)]*\)\s+Widget (\w+)\(',
  multiLine: true,
);

void main() {
  group('pokedexPagePreviews', () {
    test('AC-E7 every preview of the page is annotated for both themes and '
        'listed', () {
      final source = File('lib/app/previews/pokedex_page_preview.dart')
          .readAsStringSync();

      final annotated = _annotated
          .allMatches(source)
          .map((match) => match.group(1)!)
          .toSet();

      expect(annotated, hasLength(pokedexPagePreviews.length));
      for (final name in annotated) {
        expect(source, contains(': $name,'));
      }
    });

    testWidgets('AC-E7 the page shows Charizard with the types that the '
        'preview of its detail gives it', (tester) async {
      final localizations = previewLocalizations();
      final (state, radar: _) = pokemonDetailViewStates['detail']!;
      tester.view
        ..physicalSize = const Size(1400, 1000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: localizations.locale,
          localizationsDelegates: localizations.localizationsDelegates,
          supportedLocales: localizations.supportedLocales,
          home: Align(alignment: Alignment.topLeft, child: twoPanesPreview()),
        ),
      );
      await tester.pump(AppMotion.longest);

      expect(
        find.byType(TypeChip),
        findsNWidgets((state as PokemonDetailLoaded).detail.types.length),
      );
    });

    for (final MapEntry(key: name, value: preview)
        in pokedexPagePreviews.entries) {
      for (final (theme, data) in [
        ('light', AppTheme.light),
        ('dark', AppTheme.dark),
      ]) {
        testWidgets('AC-E7 the preview $name draws the page in the $theme '
            'theme without the flow that leads to it', (tester) async {
          final localizations = previewLocalizations();
          tester.view
            ..physicalSize = const Size(1400, 1000)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: data,
              locale: localizations.locale,
              localizationsDelegates: localizations.localizationsDelegates,
              supportedLocales: localizations.supportedLocales,
              home: Align(alignment: Alignment.topLeft, child: preview()),
            ),
          );
          await tester.pump(AppMotion.longest);

          expect(tester.takeException(), isNull);
          expect(find.byType(PokedexPage), findsOneWidget);
        });
      }
    }
  });
}
