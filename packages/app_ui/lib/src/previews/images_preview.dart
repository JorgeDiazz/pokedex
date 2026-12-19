import 'dart:async';
import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

final Uri _source = Uri.parse('preview:sprite');

/// An image that loads its bytes: still on its way, failed and arrived.
@ThemedPreview(name: 'Image loader', group: 'Images')
Widget imageLoaderPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => Row(
    children: [
      for (final load in [
        (_) => Completer<Uint8List>().future,
        (_) => Future<Uint8List>.error(const FormatException()),
        (_) => Future.syncValue(Uint8List(0)),
      ])
        SizedBox.square(
          dimension: AppMetrics.regular.sprite,
          child: ImageLoader(
            source: _source,
            load: load,
            builder: (context, image) => image.failed
                ? const SpritePlaceholder(glyph: '?')
                : image.bytes == null
                ? const Skeleton()
                : PreviewSprite(color: palette[AppType.electric].accent),
          ),
        ),
    ],
  ),
);
