import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// The font files that the app packages, which every text of the interface
/// is drawn with.
List<File> _packagedFonts() =>
    Directory('packages/app_ui/assets/fonts')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.ttf'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

/// The characters that the font in [bytes] draws: the ones its `cmap` table
/// maps to a glyph.
///
/// It reads the Unicode subtables of formats 4 and 12, the two that a
/// TrueType font uses for text.
// ponytail: only formats 4 and 12; a font with another format fails the
// test that expects characters, so it cannot pass by reading nothing.
Set<int> _charactersOf(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final tables = data.getUint16(4);
  var cmap = -1;
  for (var index = 0; index < tables; index++) {
    final record = 12 + index * 16;
    if (ascii.decode(bytes.sublist(record, record + 4)) == 'cmap') {
      cmap = data.getUint32(record + 8);
    }
  }
  if (cmap < 0) return {};
  final characters = <int>{};
  for (var index = 0; index < data.getUint16(cmap + 2); index++) {
    final record = cmap + 4 + index * 8;
    final platform = data.getUint16(record);
    final encoding = data.getUint16(record + 2);
    final unicode =
        platform == 0 || (platform == 3 && {1, 10}.contains(encoding));
    if (!unicode) continue;
    final table = cmap + data.getUint32(record + 4);
    switch (data.getUint16(table)) {
      case 4:
        characters.addAll(_format4(data, table));
      case 12:
        characters.addAll(_format12(data, table));
    }
  }
  return characters;
}

Iterable<int> _format4(ByteData data, int table) sync* {
  final segments = data.getUint16(table + 6) ~/ 2;
  final ends = table + 14;
  final starts = ends + segments * 2 + 2;
  final deltas = starts + segments * 2;
  final ranges = deltas + segments * 2;
  for (var segment = 0; segment < segments; segment++) {
    final start = data.getUint16(starts + segment * 2);
    final end = data.getUint16(ends + segment * 2);
    final delta = data.getUint16(deltas + segment * 2);
    final range = ranges + segment * 2;
    final rangeOffset = data.getUint16(range);
    for (var code = start; code <= end && code != 0xFFFF; code++) {
      final glyph = rangeOffset == 0
          ? (code + delta) & 0xFFFF
          : data.getUint16(range + rangeOffset + (code - start) * 2);
      if (glyph != 0) yield code;
    }
  }
}

Iterable<int> _format12(ByteData data, int table) sync* {
  for (var group = 0; group < data.getUint32(table + 12); group++) {
    final record = table + 16 + group * 12;
    final start = data.getUint32(record);
    final glyph = data.getUint32(record + 8);
    for (var code = start; code <= data.getUint32(record + 4); code++) {
      if (glyph + code - start != 0) yield code;
    }
  }
}

/// The characters of [text] that are not in [characters].
Set<String> _outside(String text, Set<int> characters) => {
  for (final rune in text.runes)
    if (!characters.contains(rune)) String.fromCharCode(rune),
};

/// Every text of the translations, by the file it is in.
Map<String, String> _translations() => {
  for (final file in Directory('lib/l10n/arb').listSync().whereType<File>())
    if (file.path.endsWith('.arb'))
      file.path: [
        for (final MapEntry(:key, :value) in (jsonDecode(
          file.readAsStringSync(),
        ) as Map<String, dynamic>).entries)
          if (!key.startsWith('@') && value is String) value,
      ].join(),
};

void main() {
  group('packaged fonts', () {
    test('AC-I1 reads from each font file the characters it draws', () {
      final fonts = _packagedFonts();

      expect(fonts, hasLength(2));
      for (final font in fonts) {
        final characters = _charactersOf(font.readAsBytesSync());

        expect(characters, hasLength(greaterThan(200)), reason: font.path);
        expect(_outside('Pokédex ¿Ñandú? — 0…9', characters), isEmpty);
        expect(_outside('Peso ≥ 90 kg, ő', characters), equals({'≥', 'ő'}));
      }
    });

    test('AC-I1 every character of the translations is drawn by every '
        'packaged font, so no text needs a font from outside', () {
      final translations = _translations();

      expect(translations, isNotEmpty);
      for (final font in _packagedFonts()) {
        final characters = _charactersOf(font.readAsBytesSync());

        for (final MapEntry(key: file, value: texts) in translations.entries) {
          expect(
            _outside(texts, characters),
            isEmpty,
            reason: '${font.path} and $file',
          );
        }
      }
    });
  });
}
