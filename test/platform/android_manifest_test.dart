import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the manifest of the Android release build', () {
    test('AC-N3 asks for the permission to use the network', () {
      // Only the debug and profile manifests carry it from the template, for
      // the tools: a release build without it cannot make a single request.
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();

      expect(
        RegExp(
          r'<uses-permission\s+android:name="android\.permission\.INTERNET"',
        ).hasMatch(manifest),
        isTrue,
      );
    });
  });
}
