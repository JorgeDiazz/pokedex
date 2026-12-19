import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/previews/pokedex_view_preview.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';

/// The marks of the opened rows of the first page of the previews:
/// Bulbasaur, grass and poison; Charmander, fire; and Charizard, fire and
/// flying. The other rows were not opened.
void main() {
  group(PokedexView, () {
    const english = Locale('en');
    final l10n = lookupAppLocalizations(english);
    final palette = AppTypePalette.light;

    Future<List<EntryRow>> pumpRows(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: english,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: pokedexViewScreen(
            pokedexViewStates['list']!,
            size: const Size(390, 1600),
          ),
        ),
      );
      await tester.pump(AppMotion.longest);
      return tester.widgetList<EntryRow>(find.byType(EntryRow)).toList();
    }

    testWidgets('AC-L15 marks a row of two types with the colors of both, '
        'in the order of PokéAPI', (tester) async {
      final rows = await pumpRows(tester);

      expect(rows[0].mark, equals(palette[AppType.grass]));
      expect(rows[0].secondMark, equals(palette[AppType.poison]));
      expect(rows[5].mark, equals(palette[AppType.fire]));
      expect(rows[5].secondMark, equals(palette[AppType.flying]));
    });

    testWidgets('AC-L15 marks a row of one type with its color alone', (
      tester,
    ) async {
      final rows = await pumpRows(tester);

      expect(rows[3].mark, equals(palette[AppType.fire]));
      expect(rows[3].secondMark, isNull);
    });

    testWidgets('AC-L15 tells screen readers that a row of one type or of '
        'two is saved, and that one that was not opened is not', (
      tester,
    ) async {
      final rows = await pumpRows(tester);

      expect(
        [
          for (final index in [0, 1, 3, 5]) rows[index].semanticLabel,
        ],
        equals([
          l10n.entryLabelSaved('Bulbasaur', 1),
          l10n.entryLabel('Ivysaur', 2),
          l10n.entryLabelSaved('Charmander', 4),
          l10n.entryLabelSaved('Charizard', 6),
        ]),
      );
      expect(rows[1].mark, isNull);
    });
  });
}
