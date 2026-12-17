import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(AppTheme, () {
    test('AC-U1 light is a light theme', () {
      expect(AppTheme.light.brightness, equals(Brightness.light));
    });

    test('AC-U1 dark is a dark theme', () {
      expect(AppTheme.dark.brightness, equals(Brightness.dark));
    });
  });
}
