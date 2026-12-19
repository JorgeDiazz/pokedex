// Draws the icon of the app from the tokens of the design (AC-U2).
//
// One drawing for every platform: the poster field of the design, from
// grass to poison like the poster of #0001, and the number sign of every
// entry in ink. It writes the PNG of each size of Android, iOS and the web,
// the SVG of the tab and the two layers of the adaptive icon of Android:
//
//     dart run tool/icons.dart
//
// It draws without any library, so every system gives the same pixels, and
// the tests compare the committed images with them.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// The grid of an adaptive icon of Android, in units. Everything is drawn
/// on it, and the sign stays inside the circle that every launcher shows.
const _grid = 108.0;

/// The `ink` token, and the `accent` of the types grass and poison.
const _ink = 0x141A15;
const _grass = 0x7BD26B;
const _poison = 0xC891EC;

/// The number sign: two bars standing and two lying, as left, top, width
/// and height on the grid.
const _sign = [
  (41.0, 29.0, 9.0, 50.0),
  (58.0, 29.0, 9.0, 50.0),
  (34.0, 40.0, 40.0, 9.0),
  (34.0, 59.0, 40.0, 9.0),
];

/// The gradient of a poster, at 125 degrees over the square: from its start
/// to its end on the grid, the first color until 22 % and the second from
/// 78 %.
const _from = (-7.56, 10.8);
const _to = (115.56, 97.2);
const _firstStop = 0.22;
const _lastStop = 0.78;

/// Samples per side of each pixel, which smooth the edges of the sign.
const _samples = 4;

/// The pixel sizes of the PNG of each platform, by their path from [root].
///
/// The ones of iOS come from the list of its icon set.
Map<String, int> pngIcons(Directory root) {
  const res = 'android/app/src/main/res';
  const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  final iconSet = jsonDecode(
    File('${root.path}/$ios/Contents.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    '$res/mipmap-mdpi/ic_launcher.png': 48,
    '$res/mipmap-hdpi/ic_launcher.png': 72,
    '$res/mipmap-xhdpi/ic_launcher.png': 96,
    '$res/mipmap-xxhdpi/ic_launcher.png': 144,
    '$res/mipmap-xxxhdpi/ic_launcher.png': 192,
    for (final image
        in (iconSet['images'] as List).cast<Map<String, dynamic>>())
      '$ios/${image['filename']}':
          (double.parse((image['size'] as String).split('x').first) *
                  int.parse((image['scale'] as String).replaceAll('x', '')))
              .round(),
    'web/favicon.png': 32,
    'web/icons/Icon-192.png': 192,
    'web/icons/Icon-512.png': 512,
    'web/icons/Icon-maskable-192.png': 192,
    'web/icons/Icon-maskable-512.png': 512,
  };
}

/// The drawings that are text, by their path from the root: the icon of the
/// tab and the two layers of the adaptive icon of Android.
final Map<String, String> vectorIcons = {
  'web/favicon.svg': _svg(),
  'android/app/src/main/res/drawable/ic_launcher_background.xml':
      _androidField(),
  'android/app/src/main/res/drawable/ic_launcher_foreground.xml':
      _androidSign(),
};

/// The icon as a PNG of [size] by [size] pixels, in RGB without alpha: an
/// icon of iOS may not have transparency.
Uint8List drawPng(int size) {
  final png = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final body = [...ascii.encode(type), ...data];
    png
      ..add(_uint32(data.length))
      ..add(body)
      ..add(_uint32(_crc32(body)));
  }

  chunk('IHDR', [..._uint32(size), ..._uint32(size), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(scanlines(size)));
  chunk('IEND', []);
  return png.takeBytes();
}

/// The rows of the icon at [size] pixels, as a PNG keeps them before it
/// compresses them: each row starts with a byte that says it is not
/// filtered, followed by the red, the green and the blue of each pixel.
Uint8List scanlines(int size) {
  final rows = Uint8List(size * (size * 3 + 1));
  var at = 0;
  for (var y = 0; y < size; y++) {
    rows[at++] = 0;
    for (var x = 0; x < size; x++) {
      var red = 0;
      var green = 0;
      var blue = 0;
      for (var sy = 0; sy < _samples; sy++) {
        for (var sx = 0; sx < _samples; sx++) {
          final color = _colorAt(
            (x + (sx + 0.5) / _samples) * _grid / size,
            (y + (sy + 0.5) / _samples) * _grid / size,
          );
          red += color >> 16;
          green += color >> 8 & 0xFF;
          blue += color & 0xFF;
        }
      }
      const count = _samples * _samples;
      rows[at++] = (red / count).round();
      rows[at++] = (green / count).round();
      rows[at++] = (blue / count).round();
    }
  }
  return rows;
}

/// The color of the drawing at the point [x], [y] of the grid.
int _colorAt(double x, double y) {
  for (final (left, top, width, height) in _sign) {
    if (x >= left && x < left + width && y >= top && y < top + height) {
      return _ink;
    }
  }
  final (dx, dy) = (_to.$1 - _from.$1, _to.$2 - _from.$2);
  final along =
      ((x - _from.$1) * dx + (y - _from.$2) * dy) / (dx * dx + dy * dy);
  final share = ((along - _firstStop) / (_lastStop - _firstStop)).clamp(
    0.0,
    1.0,
  );
  int mix(int shift) {
    final first = _grass >> shift & 0xFF;
    final last = _poison >> shift & 0xFF;
    return (first + (last - first) * share).round();
  }

  return mix(16) << 16 | mix(8) << 8 | mix(0);
}

String _hex(int color) => color.toRadixString(16).padLeft(6, '0').toUpperCase();

String _number(double value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';

/// The sign as the commands of a path: one rectangle for each bar, with
/// the commas that Android writes or the spaces of an SVG.
String _signPath({required bool android}) {
  String bar((double, double, double, double) rectangle) {
    final [left, top, width, height] = [
      rectangle.$1,
      rectangle.$2,
      rectangle.$3,
      rectangle.$4,
    ].map(_number).toList();
    return android
        ? 'M$left,${top}h${width}v${height}h-${width}z'
        : 'M$left ${top}h${width}v${height}H${left}z';
  }

  return _sign.map(bar).join();
}

String _svg() =>
    '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108">
  <!-- Drawn by tool/icons.dart: run it instead of editing this file. -->
  <linearGradient id="field" gradientUnits="userSpaceOnUse" x1="${_number(_from.$1)}" y1="${_number(_from.$2)}" x2="${_number(_to.$1)}" y2="${_number(_to.$2)}">
    <stop offset="$_firstStop" stop-color="#${_hex(_grass)}"/>
    <stop offset="$_lastStop" stop-color="#${_hex(_poison)}"/>
  </linearGradient>
  <rect width="108" height="108" fill="url(#field)"/>
  <path fill="#${_hex(_ink)}" d="${_signPath(android: false)}"/>
</svg>
''';

String _androidField() =>
    '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Drawn by tool/icons.dart: run it instead of editing this file. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:pathData="M0,0h108v108h-108z">
        <aapt:attr name="android:fillColor">
            <gradient
                android:type="linear"
                android:startX="${_number(_from.$1)}"
                android:startY="${_number(_from.$2)}"
                android:endX="${_number(_to.$1)}"
                android:endY="${_number(_to.$2)}">
                <item android:offset="$_firstStop" android:color="#FF${_hex(_grass)}" />
                <item android:offset="$_lastStop" android:color="#FF${_hex(_poison)}" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
''';

String _androidSign() =>
    '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Drawn by tool/icons.dart: run it instead of editing this file. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#FF${_hex(_ink)}"
        android:pathData="${_signPath(android: true)}" />
</vector>
''';

List<int> _uint32(int value) => [
  value >> 24 & 0xFF,
  value >> 16 & 0xFF,
  value >> 8 & 0xFF,
  value & 0xFF,
];

final List<int> _crcTable = [
  for (var n = 0; n < 256; n++)
    List.generate(
      8,
      (_) => 0,
    ).fold(n, (c, _) => c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1),
];

int _crc32(List<int> bytes) =>
    bytes.fold(
      0xFFFFFFFF,
      (crc, byte) => _crcTable[(crc ^ byte) & 0xFF] ^ (crc >> 8),
    ) ^
    0xFFFFFFFF;

void main() {
  final root = Directory.current;
  for (final MapEntry(key: path, value: size) in pngIcons(root).entries) {
    File('${root.path}/$path').writeAsBytesSync(drawPng(size));
  }
  for (final MapEntry(key: path, value: content) in vectorIcons.entries) {
    File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }
  stdout.writeln('Drew the icons of Android, iOS and the web.');
}
