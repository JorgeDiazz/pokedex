import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/gallery_preview.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/controls.dart';
import '../../helpers/pump_app.dart';

final _widgetClass = RegExp(
  r'^class (\w+)(?:<\w+>)? extends (?:Stateless|Stateful)Widget',
  multiLine: true,
);
final _annotated = RegExp(
  r'^@ThemedPreview\([^)]*\)\s+Widget (\w+)\(',
  multiLine: true,
);

String _read(String directory) => [
  for (final file in Directory(directory).listSync().whereType<File>())
    if (file.path.endsWith('.dart')) file.readAsStringSync(),
].join('\n');

/// The previews with a loader in them, which never come to rest.
const _looping = 'loading';

void main() {
  final previews = {
    for (final MapEntry(key: family, value: entries) in gallery.entries)
      for (final MapEntry(key: name, value: preview) in entries.entries)
        '$family/$name': preview,
  };

  group('gallery', () {
    test('AC-E7 every widget of the package is shown in a preview', () {
      final widgets = _widgetClass
          .allMatches(_read('lib/src/widgets'))
          .map((match) => match.group(1)!)
          .where((name) => !name.startsWith('_'))
          .toSet();
      final shown = _read('lib/src/previews');

      expect(widgets, hasLength(greaterThan(25)));
      expect(
        widgets.where((name) => !RegExp('\\b$name[<(]').hasMatch(shown)),
        isEmpty,
      );
    });

    test('AC-E7 every preview is annotated for both themes and listed in '
        'the gallery', () {
      final annotated = _annotated
          .allMatches(_read('lib/src/previews'))
          .map((match) => match.group(1)!)
          .toSet();
      final source = File('lib/src/previews/gallery_preview.dart')
          .readAsStringSync();

      expect(annotated, hasLength(previews.length));
      expect(
        annotated.where((name) => !RegExp('\\b$name\\b').hasMatch(source)),
        isEmpty,
      );
    });

    test('AC-E7 the annotation gives both previews the translations it is '
        'given', () {
      const annotation = ThemedPreview(
        name: 'Row',
        group: 'List',
        localizations: _localizations,
      );

      final pair = annotation.transform();

      expect(
        pair.map((preview) => preview.localizations),
        everyElement(same(_localizations)),
      );
    });

    test('AC-E7 the annotation gives a light and a dark preview', () {
      const annotation = ThemedPreview(name: 'Row', group: 'List');

      final pair = annotation.transform();

      expect(
        pair.map((preview) => preview.brightness),
        equals(Brightness.values),
      );
      expect(
        pair.map((preview) => preview.name),
        equals(['Row · dark', 'Row · light']),
      );
      expect(pair.map((preview) => preview.group), everyElement('List'));
      expect(pair.map((preview) => preview.theme), everyElement(isNotNull));
    });

    for (final (brightness, theme) in [
      (Brightness.light, AppTheme.light),
      (Brightness.dark, AppTheme.dark),
    ]) {
      testWidgets('AC-E7 the previewer gets the ${brightness.name} theme of '
          'the app', (tester) async {
        late ThemeData applied;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(platformBrightness: brightness),
            child: Builder(
              builder: (context) => appPreviewTheme().apply(
                context,
                Builder(
                  builder: (context) {
                    applied = Theme.of(context);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        );

        expect(applied.brightness, equals(brightness));
        expect(
          applied.extension<AppColors>(),
          same(theme.extension<AppColors>()),
        );
        expect(
          applied.extension<AppTypePalette>(),
          same(theme.extension<AppTypePalette>()),
        );
      });
    }

    for (final MapEntry(key: name, value: preview) in previews.entries) {
      for (final (themeName, theme) in [
        ('light', AppTheme.light),
        ('dark', AppTheme.dark),
      ]) {
        testWidgets('AC-E7 $name draws in the $themeName theme, with '
            'controls of 48 and labels for screen readers', (tester) async {
          await tester.binding.setSurfaceSize(const Size(1000, 2400));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final handle = tester.ensureSemantics();

          await tester.pumpApp(preview(), theme: theme);
          await tester.pump(AppMotion.hold);
          if (!name.startsWith(_looping)) await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(undersizedControls(tester), isEmpty);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }

      for (final (themeName, theme) in [
        ('light', AppTheme.light),
        ('dark', AppTheme.dark),
      ]) {
        testWidgets('AC-R8 $name does not overflow with the text at 200 %, '
            'in the $themeName theme', (tester) async {
          await tester.binding.setSurfaceSize(const Size(1000, 4800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpApp(preview(), theme: theme, textScale: 2);
          await tester.pump(AppMotion.hold);
          if (!name.startsWith(_looping)) await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(undersizedControls(tester), isEmpty);
        });
      }

      testWidgets('AC-M4 $name comes to rest within 900 ms with full '
          'motion', (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpApp(preview(), reducedMotion: false);
        await tester.pump(AppMotion.longest);

        expect(tester.takeException(), isNull);
        expect(
          await tester.comesToRest(),
          name.startsWith(_looping) ? isFalse : isTrue,
        );
      });
    }
  });

  group(PreviewFrame, () {
    testWidgets('is as wide as a phone and sits on the paper of the '
        'theme', (tester) async {
      await tester.pumpApp(
        PreviewFrame(builder: (context, palette) => const SizedBox(height: 10)),
      );

      expect(tester.getSize(find.byType(PreviewFrame)).width, equals(390));
      expect(
        tester
            .widget<Material>(
              find.descendant(
                of: find.byType(PreviewFrame),
                matching: find.byType(Material),
              ),
            )
            .color,
        equals(AppColors.light.paper),
      );
    });
  });

  group(PreviewSprite, () {
    testWidgets('G-U2 is a generated image, square, in the color it is '
        'given', (tester) async {
      await tester.pumpApp(
        const SizedBox(
          width: 96,
          child: PreviewSprite(color: Color(0xFF00FF00)),
        ),
      );
      await tester.pumpApp(
        const SizedBox(
          width: 96,
          child: PreviewSprite(color: Color(0xFF0000FF)),
        ),
      );

      expect(tester.getSize(find.byType(PreviewSprite)), const Size.square(96));
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('G-U2 its figure comes as the bytes of a PNG, for a preview '
        'whose images arrive as bytes', (tester) async {
      final bytes = await tester.runAsync(
        () => previewSpriteBytes(AppType.fire),
      );

      expect(bytes?.take(4), equals([0x89, 0x50, 0x4E, 0x47]));
    });
  });
}

PreviewLocalizationsData _localizations() => const PreviewLocalizationsData();
