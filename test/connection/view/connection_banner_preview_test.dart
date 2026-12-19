import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/connection/previews/connection_banner_preview.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex/l10n/preview_localizations.dart';

final _annotated = RegExp(
  r'^@ThemedPreview\([^)]*\)\s+Widget (\w+)\(',
  multiLine: true,
);

void main() {
  group('connectionBannerPreviews', () {
    test('AC-E7 every preview of the notice is annotated for both themes and '
        'listed', () {
      final source = File(
        'lib/connection/previews/connection_banner_preview.dart',
      ).readAsStringSync();

      final annotated = _annotated
          .allMatches(source)
          .map((match) => match.group(1)!)
          .toSet();

      expect(annotated, hasLength(connectionBannerPreviews.length));
      for (final name in annotated) {
        expect(source, contains(': $name,'));
      }
    });

    for (final MapEntry(key: name, value: preview)
        in connectionBannerPreviews.entries) {
      for (final (theme, data) in [
        ('light', AppTheme.light),
        ('dark', AppTheme.dark),
      ]) {
        testWidgets('AC-E7 the preview $name draws the notice in the $theme '
            'theme without the flow that leads to it', (tester) async {
          final localizations = previewLocalizations();
          tester.view
            ..physicalSize = const Size(1000, 1000)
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
          expect(find.byType(ConnectionBanner), findsOneWidget);
        });
      }
    }
  });
}
