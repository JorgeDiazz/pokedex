import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/icons.dart';

/// The pixel at [x], [y] of the scanlines of a square of [size], as RGB.
List<int> _pixel(Uint8List rows, int size, int x, int y) {
  final start = y * (size * 3 + 1) + 1 + x * 3;
  return rows.sublist(start, start + 3);
}

void main() {
  group('drawPng', () {
    test(
      'AC-U2 draws a square PNG of the size asked, without transparency',
      () {
        final png = drawPng(48);
        int at(int offset) => ByteData.sublistView(png).getUint32(offset);

        expect(png.sublist(0, 8), equals([137, 80, 78, 71, 13, 10, 26, 10]));
        expect([at(16), at(20)], equals([48, 48]));
        // Eight bits of red, green and blue: type 2, no alpha.
        expect(png.sublist(24, 26), equals([8, 2]));
      },
    );

    test('AC-U2 keeps in the PNG the rows of the drawing', () {
      final png = drawPng(20);
      final data = BytesBuilder();
      for (var offset = 8; offset < png.length;) {
        final length = ByteData.sublistView(png).getUint32(offset);
        final type = String.fromCharCodes(png.sublist(offset + 4, offset + 8));
        if (type == 'IDAT') {
          data.add(png.sublist(offset + 8, offset + 8 + length));
        }
        offset += 12 + length;
      }

      expect(zlib.decode(data.takeBytes()), equals(scanlines(20)));
    });
  });

  group('scanlines', () {
    // On the grid of 108 of an adaptive icon, a pixel is a unit.
    final rows = scanlines(108);

    test('AC-U2 draws the number sign in ink', () {
      expect(_pixel(rows, 108, 45, 35), equals([0x14, 0x1A, 0x15]));
    });

    test('AC-U2 draws the field from grass to poison, as a poster of '
        '#0001', () {
      expect(_pixel(rows, 108, 0, 0), equals([0x7B, 0xD2, 0x6B]));
      expect(_pixel(rows, 108, 107, 107), equals([0xC8, 0x91, 0xEC]));
    });

    test('AC-U2 leaves the counter of the sign to the field', () {
      expect(_pixel(rows, 108, 54, 54), isNot(equals([0x14, 0x1A, 0x15])));
    });
  });
}
