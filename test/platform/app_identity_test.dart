import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/icons.dart';

const _name = 'Pokédex';

/// The `paper` token of the design: the background of every screen, which
/// the launch screens show too, so that the app starts on its own color
/// (decision 0010).
const ({String light, String dark}) _paper = (
  light: '#F4F6F4',
  dark: '#0F110F',
);

String _read(String path) => File(path).readAsStringSync();

/// The value of the color resource [name] in the Android values at [path].
String? _androidColor(String path, String name) =>
    RegExp('<color name="$name">(#[0-9A-Fa-f]+)</color>')
        .firstMatch(_read(path))
        ?.group(1)
        ?.toUpperCase();

/// The size of the PNG at [path] and its rows, as they were drawn.
(int, List<int>) _drawnRows(String path) {
  final png = File(path).readAsBytesSync();
  final data = BytesBuilder();
  for (var offset = 8; offset < png.length;) {
    final length = ByteData.sublistView(png).getUint32(offset);
    final type = String.fromCharCodes(png.sublist(offset + 4, offset + 8));
    if (type == 'IDAT') data.add(png.sublist(offset + 8, offset + 8 + length));
    offset += 12 + length;
  }
  return (
    ByteData.sublistView(png).getUint32(16),
    zlib.decode(data.takeBytes()),
  );
}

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

  group('every platform', () {
    test('AC-U2 shows the icon that tool/icons.dart draws, in every size', () {
      final icons = pngIcons(Directory.current);

      expect(icons, hasLength(greaterThan(20)));
      for (final MapEntry(key: path, value: size) in icons.entries) {
        final (width, rows) = _drawnRows(path);

        expect(width, equals(size), reason: path);
        expect(rows, equals(scanlines(size)), reason: path);
      }
    });

    test('AC-U2 draws the icon of the tab and the adaptive icon of Android '
        'from the same drawing', () {
      for (final MapEntry(key: path, value: content) in vectorIcons.entries) {
        expect(_read(path), equals(content), reason: path);
      }
    });
  });

  group('the launch screens', () {
    const res = 'android/app/src/main/res';

    test(
      'AC-U2 draw an adaptive icon on Android, also for the themed icons',
      () {
        final icon = _read('$res/mipmap-anydpi-v26/ic_launcher.xml');

        expect(
          _read('android/app/src/main/AndroidManifest.xml'),
          contains('android:icon="@mipmap/ic_launcher"'),
        );
        for (final layer in ['background', 'foreground', 'monochrome']) {
          expect(icon, contains('<$layer android:drawable='), reason: layer);
        }
      },
    );

    test('AC-U2 start Android on the background of the app, light and '
        'dark', () {
      expect(_androidColor('$res/values/colors.xml', 'paper'), _paper.light);
      expect(
        _androidColor('$res/values-night/colors.xml', 'paper'),
        _paper.dark,
      );
      for (final styles in ['values', 'values-night']) {
        final content = _read('$res/$styles/styles.xml');

        // Android 12 and later draw their own launch screen with this color.
        expect(
          content,
          contains('"android:windowSplashScreenBackground"'),
          reason: styles,
        );
        expect(
          RegExp('>@color/paper<').allMatches(content),
          hasLength(3),
          reason: '$styles: the launch, the splash and the window',
        );
      }
    });

    test('AC-U2 start iOS on the background of the app, light and dark', () {
      const assets = 'ios/Runner/Assets.xcassets';
      final storyboard = _read('ios/Runner/Base.lproj/LaunchScreen.storyboard');
      final colors = jsonDecode(
        _read('$assets/LaunchBackground.colorset/Contents.json'),
      ) as Map<String, dynamic>;
      // The components are written as `0xF4`.
      String hexOf(Map<String, dynamic> entry) {
        final color = entry['color'] as Map<String, dynamic>;
        final components = color['components'] as Map<String, dynamic>;
        final hex = [
          for (final channel in ['red', 'green', 'blue'])
            (components[channel] as String).substring(2),
        ].join();
        return '#$hex'.toUpperCase();
      }

      final [light, dark] = (colors['colors'] as List)
          .cast<Map<String, dynamic>>();

      expect(
        storyboard,
        contains('<color key="backgroundColor" name="LaunchBackground"/>'),
      );
      expect(storyboard, isNot(contains('<imageView')));
      expect(hexOf(light), equals(_paper.light));
      expect(dark['appearances'], isNotNull);
      expect(hexOf(dark), equals(_paper.dark));
    });

    test('AC-U2 start the web on the background of the app, light and '
        'dark, with the icon in the tab', () {
      final manifest =
          jsonDecode(_read('web/manifest.json')) as Map<String, dynamic>;
      final page = _read('web/index.html');

      expect(manifest['background_color'], equals(_paper.light));
      expect(manifest['theme_color'], equals(_paper.light));
      for (final color in [_paper.light, _paper.dark]) {
        expect(page, contains('background: $color'), reason: color);
        expect(page, contains('content="$color"'), reason: color);
      }
      expect(page, contains('<link rel="icon" href="favicon.svg"'));
    });
  });
}
