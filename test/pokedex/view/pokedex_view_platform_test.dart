import 'package:app_ui/app_ui.dart';
import 'package:flutter/foundation.dart';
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
            // A theme fixes its platform when it is built: `AppTheme.light`
            // was built once, for the platform of the first test. This one
            // follows each variant, as the theme of a device does.
            theme: AppTheme.light.copyWith(platform: defaultTargetPlatform),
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
