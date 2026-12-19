import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A PNG of one transparent pixel.
final _pixel = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group(SpriteFlight, () {
    const number = '#0006';
    const rowRect = Rect.fromLTWH(0, 0, 40, 40);
    const posterRect = Rect.fromLTWH(300, 400, 200, 200);

    /// A row with [sprite] at [rowRect] that opens a poster whose place of
    /// the artwork, at [posterRect], holds nothing.
    Widget app(Widget sprite) => MaterialApp(
      home: Builder(
        builder: (context) => Stack(
          children: [
            Positioned.fromRect(
              rect: rowRect,
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => Stack(
                      children: [
                        Positioned.fromRect(
                          rect: posterRect,
                          child: const SpriteFlight(
                            number: number,
                            child: SizedBox.expand(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child: SpriteFlight(number: number, child: sprite),
              ),
            ),
          ],
        ),
      ),
    );

    Rect rectOf(WidgetTester tester, Finder finder) => tester.getRect(finder);

    testWidgets('AC-M1 a sprite flies from its row to the place of the '
        'artwork with the image of the row', (tester) async {
      final image = Image.memory(_pixel);
      await tester.pumpWidget(app(image));

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final flying = find.byWidget(image);
      expect(flying, findsOneWidget);
      final rect = rectOf(tester, flying);
      expect(rect, isNot(equals(rowRect)));
      expect(rect, isNot(equals(posterRect)));
      expect(rect.width, greaterThan(rowRect.width));
      expect(rect.width, lessThan(posterRect.width));
    });

    testWidgets('AC-M1 the sprite of the row flies back when the poster '
        'closes, though the place of the artwork holds nothing', (
      tester,
    ) async {
      final image = Image.memory(_pixel);
      await tester.pumpWidget(app(image));
      await tester.tap(find.byType(GestureDetector));
      await tester.pumpAndSettle();

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final flying = find.byWidget(image);
      expect(flying, findsOneWidget);
      expect(rectOf(tester, flying), isNot(equals(rowRect)));
    });

    testWidgets('AC-M1 a row without an image flies what stands for it', (
      tester,
    ) async {
      const placeholder = ColoredBox(color: Color(0xFF000000));
      await tester.pumpWidget(app(placeholder));

      await tester.tap(find.byType(GestureDetector));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final flying = find.byWidget(placeholder);
      expect(flying, findsOneWidget);
      expect(rectOf(tester, flying), isNot(equals(rowRect)));
    });

    test('AC-M1 a row and the poster of one Pokémon share their tag, and '
        'two Pokémon do not', () {
      expect(SpriteFlight.tagOf('#0006'), equals(SpriteFlight.tagOf('#0006')));
      expect(
        SpriteFlight.tagOf('#0006'),
        isNot(equals(SpriteFlight.tagOf('#0025'))),
      );
    });
  });

  group(SpriteLanding, () {
    bool shown(WidgetTester tester, String number) => tester
        .widget<Visibility>(
          find.ancestor(
            of: find.text(number),
            matching: find.byType(Visibility),
          ),
        )
        .visible;

    testWidgets('AC-M1 keeps empty the place where a copy of its sprite '
        'lands, and only that one', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SpriteLanding(
            number: '#0006',
            child: Column(
              children: [
                SpriteFlight(number: '#0006', child: Text('#0006')),
                SpriteFlight(number: '#0025', child: Text('#0025')),
              ],
            ),
          ),
        ),
      );

      expect(shown(tester, '#0006'), isFalse);
      expect(shown(tester, '#0025'), isTrue);
    });

    testWidgets('AC-M1 shows the sprite again once the copy landed', (
      tester,
    ) async {
      Widget landing(String? number) => Directionality(
        textDirection: TextDirection.ltr,
        child: SpriteLanding(
          number: number,
          child: const SpriteFlight(number: '#0006', child: Text('#0006')),
        ),
      );
      await tester.pumpWidget(landing('#0006'));

      await tester.pumpWidget(landing(null));

      expect(shown(tester, '#0006'), isTrue);
    });
  });
}
