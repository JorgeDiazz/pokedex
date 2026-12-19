import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/previews/pokedex_page_preview.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/l10n/preview_localizations.dart';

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
