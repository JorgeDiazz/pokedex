import 'dart:async';

/// Tells the operations of its owner that their result is no longer wanted
/// (AC-N1).
///
/// An owner creates one signal for its whole life and passes it to every
/// call it makes: the Cubit of a detail passes the same one when it opens,
/// when it retries and when the connection comes back, and calls [cancel]
/// once, when it closes. An operation checks [isCancelled] or waits for
/// [whenCancelled] to abort its request.
///
/// A signal is cancelled once and stays cancelled: from then on, every call
/// that receives it makes no request.
final class CancellationSignal {
  final _cancelled = Completer<void>();

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled.isCompleted;

  /// Completes when [cancel] is called, and is already complete if it was.
  ///
  /// It never completes with an error, and never completes at all if the
  /// signal is never cancelled.
  Future<void> get whenCancelled => _cancelled.future;

  /// Cancels every operation that holds this signal.
  ///
  /// Calling it again does nothing.
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}
