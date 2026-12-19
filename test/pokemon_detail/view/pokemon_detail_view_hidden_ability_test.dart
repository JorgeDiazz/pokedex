import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/previews/pokemon_detail_view_preview.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';

/// The detail of the previews is Charizard, whose second ability, Solar
/// Power, is the hidden one.
void main() {
  group(PokemonDetailView, () {
    for (final (locale, tag) in [
      (const Locale('en'), 'HIDDEN'),
      (const Locale('es'), 'OCULTA'),
    ]) {
      testWidgets('AC-D8 tags the hidden ability, and only it, in '
          '${locale.languageCode}', (tester) async {
        final (state, :radar) = pokemonDetailViewStates['detail']!;
        tester.view
          ..physicalSize = const Size(1280, 800)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: pokemonDetailViewScreen(state, size: const Size(1280, 800)),
          ),
        );
        await tester.pump(AppMotion.longest);

        expect([
          for (final ability in tester.widgetList<Ability>(
            find.byType(Ability),
          ))
            (ability.name, ability.tag?.toUpperCase()),
        ], equals([('Blaze', null), ('Solar Power', tag)]));
        expect(find.text(tag), findsOneWidget);
      });
    }
  });
}
