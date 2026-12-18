import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/l10n/l10n.dart';

void main() {
  group('AppLocalizationsX', () {
    testWidgets('AC-I1 l10n reads the translations of the context locale', (
      tester,
    ) async {
      late AppLocalizations l10n;

      await tester.pumpWidget(
        Localizations(
          locale: const Locale('es'),
          delegates: AppLocalizations.localizationsDelegates,
          child: Builder(
            builder: (context) {
              l10n = context.l10n;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(l10n.underConstruction, equals('En construcción'));
    });
  });
}
