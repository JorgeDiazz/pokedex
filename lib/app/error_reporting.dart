import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The source that the errors of the Flutter framework are reported with.
const _flutterSource = 'flutter';

/// An [ErrorReporter] that writes to the console in every build mode.
///
/// It writes with [debugPrint], which also prints in release builds and in
/// the console of the browser; `dart:developer` writes nothing there.
///
/// It is the only implementation today. An error reporting service would be
/// connected by writing another one and passing it to the bootstrap (AC-N5).
class ConsoleErrorReporter implements ErrorReporter {
  /// Creates a reporter that writes to the console.
  const new();

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    // The framework has already written its own errors, with more detail
    // than what arrives here: see [installErrorReporting].
    if (source == _flutterSource) return;
    debugPrint('Uncaught error ($source): $error\n$stackTrace');
  }
}

/// A [BlocObserver] that sends the errors of every Bloc and Cubit to an
/// [ErrorReporter].
class ErrorReportingBlocObserver extends BlocObserver {
  /// Creates an observer that reports to the given reporter.
  const new(this._reporter);

  final ErrorReporter _reporter;

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _reporter.report(error, stackTrace, source: 'bloc.${bloc.runtimeType}');
    super.onError(bloc, error, stackTrace);
  }
}

/// Sends every uncaught error to [reporter], the single reporting point.
///
/// It covers the three places an error can escape from (AC-N5): the Flutter
/// framework, the platform dispatcher, which receives what no Flutter
/// callback caught, and every Bloc and Cubit.
///
/// The framework keeps writing its own errors to the console, as it does
/// without this, because its presentation says which widget failed. The
/// platform dispatcher would write the others, but handling them here
/// silences it, so writing those is up to [reporter].
void installErrorReporting(ErrorReporter reporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    reporter.report(
      details.exception,
      details.stack ?? StackTrace.empty,
      source: _flutterSource,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    reporter.report(error, stackTrace, source: 'platform');
    return true;
  };
  Bloc.observer = ErrorReportingBlocObserver(reporter);
}

/// Runs [body] with every uncaught error sent to [reporter].
///
/// Besides what [installErrorReporting] covers, [body] runs in a zone that
/// catches the asynchronous errors that nothing awaits. On web that zone is
/// the only way to receive them: the browser does not hand them to the
/// platform dispatcher, it only writes them to its own console.
void runWithErrorReporting(ErrorReporter reporter, void Function() body) {
  runZonedGuarded(() {
    installErrorReporting(reporter);
    body();
  }, (error, stackTrace) => reporter.report(error, stackTrace, source: 'zone'));
}
