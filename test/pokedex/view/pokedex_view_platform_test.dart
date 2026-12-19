import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/previews/pokedex_view_preview.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';

void main() {
  group(PokedexView, () {
    const english = Locale('en');

    testWidgets(
      'AC-L14 has a refresh button that can be pressed on every platform, '
      'under the theme of that platform',
      variant: TargetPlatformVariant.all(),
      (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            locale: english,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: pokedexViewScreen(pokedexViewStates['list']!),
          ),
        );
        await tester.pump(AppMotion.longest);

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(lookupAppLocalizations(english).refreshList),
          ),
          isSemantics(
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });
}
