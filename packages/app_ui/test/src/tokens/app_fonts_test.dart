import 'dart:io';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The files that the `pubspec.yaml` of the package declares for each font
/// family.
Map<String, List<String>> _declaredFonts() {
  final fonts = <String, List<String>>{};
  var family = '';
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    if (RegExp(r'^\s+- family: (.+)$').firstMatch(line) case final match?) {
      family = match.group(1)!;
    }
    if (RegExp(r'^\s+- asset: (.+)$').firstMatch(line) case final match?) {
      fonts.putIfAbsent(family, () => []).add(match.group(1)!);
    }
  }
  return fonts;
}

void main() {
  group(AppFonts, () {
    test('every family of the design is declared by the package, with a '
        'file that exists', () {
      final declared = _declaredFonts();

      for (final family in [AppFonts.display, AppFonts.body, AppFonts.mono]) {
        final name = family.replaceFirst('packages/app_ui/', '');

        expect(declared, contains(name));
        expect(
          declared[name]?.map((asset) => File(asset).existsSync()),
          everyElement(isTrue),
          reason: name,
        );
      }
    });

    test('every packaged font has its license next to it', () {
      final assets = _declaredFonts().values.expand((files) => files).toSet();

      expect(assets, isNotEmpty);
      for (final asset in assets) {
        final license = File('${File(asset).parent.path}/OFL.txt');

        expect(license.existsSync(), isTrue, reason: asset);
        expect(
          license.readAsStringSync(),
          contains('SIL OPEN FONT LICENSE Version 1.1'),
          reason: asset,
        );
      }
    });

    test('the packaged fonts are the subsets, not the whole families', () {
      final assets = _declaredFonts().values.expand((files) => files).toSet();
      final bytes = assets.fold(
        0,
        (total, asset) => total + File(asset).lengthSync(),
      );

      expect(assets, hasLength(2));
      expect(bytes, inExclusiveRange(100 * 1024, 200 * 1024));
    });
  });
}
