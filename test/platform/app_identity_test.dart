import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _name = 'Pokédex';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('Android', () {
    test('AC-U2 shows the name of the app', () {
      expect(
        _read('android/app/src/main/AndroidManifest.xml'),
        contains('android:label="$_name"'),
      );
    });
  });

  group('iOS', () {
    test('AC-U2 shows the name of the app', () {
      expect(
        _read('ios/Runner/Info.plist'),
        contains('<key>CFBundleDisplayName</key>\n\t<string>$_name</string>'),
      );
    });
  });

  group('Web', () {
    test('AC-U2 names the app in the manifest and in the tab', () {
      final manifest =
          jsonDecode(_read('web/manifest.json')) as Map<String, dynamic>;

      expect(manifest['name'], equals(_name));
      expect(manifest['short_name'], equals(_name));
      expect(_read('web/index.html'), contains('<title>$_name</title>'));
    });
  });
}
