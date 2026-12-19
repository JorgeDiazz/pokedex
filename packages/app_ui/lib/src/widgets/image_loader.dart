import 'dart:async';

import 'package:app_ui/src/tokens/app_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What an [ImageLoader] has of its image.
///
/// * `bytes` are the file of the image once it arrived, or `null`.
/// * `failed` says that the last load failed: the caller draws its
///   placeholder (AC-L13).
/// * `late` says that the bytes took longer than a placeholder waits to
///   show, so they arrived in front of the user and may make an entrance.
///   Bytes that were already at hand never do.
typedef LoadedImage = ({Uint8List? bytes, bool failed, bool late});

/// Loads the bytes of one image and builds with what it has of them.
///
/// The bytes come from outside, like a repository that keeps them for when
/// there is no connection: this component does not know where. It loads
/// when it first appears and again when [source] changes, and forgets what
/// a source that is no longer shown brings.
///
/// A load that failed is tried again when [retryToken] changes, which is
/// how a screen says that the connection came back, but only when
/// [retryOn] says that its failure may go away with it (AC-O10): an image
/// that does not exist does not start to. A load that arrived is never
/// repeated.
///
/// A load that fails with an [Exception] is an expected failure. One that
/// fails with anything else is a bug: it also goes to the error report
/// (AC-N5). Either way the image builds as failed.
class ImageLoader extends StatefulWidget {
  /// Loads the image at [source] with [load] and builds it with [builder].
  const new({
    required this.source,
    required this.load,
    required this.builder,
    this.retryToken,
    this.retryOn,
    super.key,
  });

  /// Where the image is, or `null` while that is not known: then nothing is
  /// loaded.
  final Uri? source;

  /// Loads the bytes of the image at a source.
  final Future<Uint8List> Function(Uri source) load;

  /// Builds with what there is of the image.
  final Widget Function(BuildContext context, LoadedImage image) builder;

  /// A value that changes when a failed load may be worth another try.
  final Object? retryToken;

  /// Whether a load that failed with this error is tried again when
  /// [retryToken] changes. Without it, none is.
  final bool Function(Object error)? retryOn;

  @override
  State<ImageLoader> createState() => _ImageLoaderState();
}

class _ImageLoaderState extends State<ImageLoader> {
  static const LoadedImage _nothing = (bytes: null, failed: false, late: false);

  LoadedImage _image = _nothing;

  /// Why the last load failed, or `null` while it did not.
  Object? _error;

  /// Counts the loads, so that a load that is no longer the last one is
  /// ignored when it ends.
  int _load = 0;
  Timer? _hold;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(ImageLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    final error = _error;
    if (widget.source != oldWidget.source) {
      _image = _nothing;
      _start();
    } else if (widget.retryToken != oldWidget.retryToken &&
        error != null &&
        (widget.retryOn?.call(error) ?? false)) {
      _start();
    }
  }

  void _start() {
    final load = ++_load;
    _error = null;
    _hold?.cancel();
    _held = false;
    final source = widget.source;
    if (source == null) return;
    _hold = Timer(AppMotion.hold, () => _held = true);
    unawaited(
      widget
          .load(source)
          .then(
            (bytes) =>
                _end(load, (bytes: bytes, failed: false, late: _held), null),
            onError: (Object error, StackTrace stackTrace) {
              if (error is! Exception) {
                FlutterError.reportError(
                  FlutterErrorDetails(
                    exception: error,
                    stack: stackTrace,
                    library: 'app_ui',
                    context: ErrorDescription('while loading $source'),
                  ),
                );
              }
              _end(load, (bytes: null, failed: true, late: _held), error);
            },
          ),
    );
  }

  void _end(int load, LoadedImage image, Object? error) {
    if (!mounted || load != _load) return;
    _hold?.cancel();
    _error = error;
    setState(() => _image = image);
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _image);
}
