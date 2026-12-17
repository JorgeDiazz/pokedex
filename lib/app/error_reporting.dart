import 'dart:developer' as developer;

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The part of `log` from `dart:developer` that the reporter uses.
typedef DeveloperLog = void Function(
  String message, {
  String name,
  int level,
  Object? error,
  StackTrace? stackTrace,
});

/// An [ErrorReporter] that writes to the console with `dart:developer`.
///
/// It is the only implementation today. An error reporting service would be
/// connected by writing another one and passing it to the bootstrap (AC-N5).
class DeveloperLogErrorReporter implements ErrorReporter {
  /// Creates a reporter that writes with `log`.
  const new({this._log = developer.log});

  static const _severe = 1000;

  final DeveloperLog _log;

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    _log(
      'Uncaught error',
      name: 'pokedex.$source',
      level: _severe,
      error: error,
      stackTrace: stackTrace,
    );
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
void installErrorReporting(ErrorReporter reporter) {
  FlutterError.onError = (details) => reporter.report(
    details.exception,
    details.stack ?? StackTrace.empty,
    source: 'flutter',
  );
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    reporter.report(error, stackTrace, source: 'platform');
    return true;
  };
  Bloc.observer = ErrorReportingBlocObserver(reporter);
}
