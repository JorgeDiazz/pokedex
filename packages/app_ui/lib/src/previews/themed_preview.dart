import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_ui/app_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a preview twice in the Widget Previewer, in the light theme and in
/// the dark one (AC-E7).
///
/// Every preview of the package uses it, so no component is ever looked at
/// in one theme only.
final class ThemedPreview extends MultiPreview {
  /// Creates the pair of previews called [name], in the [group] of its
  /// family of components.
  ///
  /// A screen of the app passes its [localizations], since its texts come
  /// from its translations; the components of this package take theirs by
  /// parameter and need none.
  const new({required this.name, required this.group, this.localizations});

  /// The name of the component.
  final String name;

  /// The family the component belongs to.
  final String group;

  /// The translations the previews run with.
  final PreviewLocalizations? localizations;

  @override
  List<Preview> get previews => [
    for (final brightness in Brightness.values)
      Preview(
        group: group,
        name: '$name · ${brightness.name}',
        brightness: brightness,
        theme: appPreviewTheme,
        localizations: localizations,
      ),
  ];
}

/// The themes of the app for the Widget Previewer.
PreviewThemeData appPreviewTheme() => const _AppPreviewTheme();

final class _AppPreviewTheme extends PreviewThemeData {
  const new();

  @override
  Widget apply(BuildContext context, Widget child) => Theme(
    data: MediaQuery.platformBrightnessOf(context) == Brightness.dark
        ? AppTheme.dark
        : AppTheme.light,
    child: child,
  );
}

/// The page that a preview sits on: the paper of the theme, at the width of
/// a phone unless the preview needs another one.
class PreviewFrame extends StatelessWidget {
  /// Creates the frame of a preview.
  const new({
    required this.builder,
    this.width = 390,
    this.height,
    this.padding = EdgeInsets.zero,
    this.compact = false,
    super.key,
  });

  /// Builds the preview with the type palette of its theme at hand.
  final Widget Function(BuildContext context, AppTypePalette palette) builder;

  /// The width of the frame.
  final double width;

  /// The height of the frame, for a component that fills what it gets.
  final double? height;

  /// The room around the preview.
  final EdgeInsetsGeometry padding;

  /// Whether the preview shows the compact sizes.
  final bool compact;

  @override
  Widget build(BuildContext context) => AppDensity(
    compact: compact,
    child: Builder(
      builder: (context) => Material(
        color: AppColors.of(context).paper,
        child: SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: padding,
            child: builder(context, AppTypePalette.of(context)),
          ),
        ),
      ),
    ),
  );
}

/// A generated image that stands in for a sprite or for the artwork: the
/// repository holds no image of a Pokémon (G-U2).
class PreviewSprite extends StatelessWidget {
  /// Creates the image, drawn in [color].
  const new({required this.color, super.key});

  /// The main color of the image.
  final Color color;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: CustomPaint(
      painter: _SpritePainter(color, AppColors.of(context).ink),
    ),
  );
}

/// The figure of a [PreviewSprite] in the color of [type], as the bytes of a
/// PNG of [side] pixels: for a preview whose images arrive as bytes, like
/// the ones a repository loads.
Future<Uint8List> previewSpriteBytes(AppType type, {int side = 96}) async {
  final recorder = ui.PictureRecorder();
  _SpritePainter(
    AppTypePalette.light[type].accent,
    AppColors.light.ink,
  ).paint(Canvas(recorder), Size.square(side.toDouble()));
  final image = await recorder.endRecording().toImage(side, side);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List() ?? Uint8List(0);
  } finally {
    image.dispose();
  }
}

class _SpritePainter extends CustomPainter {
  const new(this._color, this._outline);

  final Color _color;
  final Color _outline;

  /// Half of a symmetric figure on a grid of 12: `#` is outline, `o` is
  /// fill.
  static const _rows = [
    '......',
    '...###',
    '..#ooo',
    '.#oooo',
    '.#o#oo',
    '#ooooo',
    '#ooooo',
    '.#oooo',
    '..#o#o',
    '..#o.#',
    '..##..',
    '......',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / 12;
    for (final (y, row) in _rows.indexed) {
      for (final (x, mark) in row.split('').indexed) {
        if (mark == '.') continue;
        final paint = Paint()..color = mark == '#' ? _outline : _color;
        for (final column in [x, 11 - x]) {
          canvas.drawRect(
            Rect.fromLTWH(column * cell, y * cell, cell + 0.5, cell + 0.5),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SpritePainter oldDelegate) =>
      oldDelegate._color != _color || oldDelegate._outline != _outline;
}
