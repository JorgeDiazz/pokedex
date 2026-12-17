/// The single place every uncaught error is reported to (AC-N5).
///
/// The app installs one implementation at start-up and routes the errors of
/// Flutter, of the platform and of every Cubit to it. Connecting an error
/// reporting service means writing another implementation of this contract.
abstract interface class ErrorReporter {
  /// Reports an uncaught [error] with its [stackTrace].
  ///
  /// [source] names the handler that caught it, for example `flutter`.
  void report(Object error, StackTrace stackTrace, {required String source});
}
