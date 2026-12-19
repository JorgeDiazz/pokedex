import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The characters that the packaged fonts keep, from the list next to them.
Set<int> _charset() {
  final characters = <int>{};
  final lines = File('packages/app_ui/assets/fonts/charset.txt')
      .readAsLinesSync();
  for (final line in lines) {
    final range = RegExp(r'^U\+([0-9A-F]{4})(?:-([0-9A-F]{4}))?$')
        .firstMatch(line.split('#').first.trim());
    if (range == null) continue;
    final first = int.parse(range.group(1)!, radix: 16);
    final last = int.parse(range.group(2) ?? range.group(1)!, radix: 16);
    characters.addAll([for (var code = first; code <= last; code++) code]);
  }
  return characters;
}

/// The characters of [text] that are not in [charset].
Set<String> _outside(String text, Set<int> charset) => {
  for (final rune in text.runes)
    if (!charset.contains(rune)) String.fromCharCode(rune),
};

void main() {
  group('packaged fonts', () {
    test('detects a character that the fonts do not have', () {
      expect(_outside('Peso ≥ 90 kg', _charset()), equals({'≥'}));
    });

    test('every character of the translations is in the packaged fonts, so '
        'no text needs a font from outside', () {
      final charset = _charset();
      final translations = Directory('lib/l10n/arb')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.arb'));

      expect(charset, hasLength(greaterThan(200)));
      expect(translations, isNotEmpty);
      for (final file in translations) {
        final entries =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final texts = [
          for (final MapEntry(:key, :value) in entries.entries)
            if (!key.startsWith('@') && value is String) value,
        ];

        expect(_outside(texts.join(), charset), isEmpty, reason: file.path);
      }
    });
  });
}
