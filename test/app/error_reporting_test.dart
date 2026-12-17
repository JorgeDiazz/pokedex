import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/error_reporting.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

typedef _Report = ({Object error, StackTrace stackTrace, String source});

class _RecordingErrorReporter implements ErrorReporter {
  final reports = <_Report>[];

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    reports.add((error: error, stackTrace: stackTrace, source: source));
  }
}

// A double that only exists for this test, so it stays in this file.
// ignore: prefer_file_naming_conventions
class _FailingCubit extends Cubit<int> {
  new() : super(0);

  void fail(Object error, StackTrace stackTrace) => addError(error, stackTrace);
}

void main() {
  final error = StateError('boom');
  final stackTrace = StackTrace.fromString('#0 somewhere');

  group(DeveloperLogErrorReporter, () {
    test('AC-N5 writes the error to the developer log as severe', () {
      final logged = <Map<String, Object?>>[];
      DeveloperLogErrorReporter(
        log: (message, {name = '', level = 0, error, stackTrace}) {
          logged.add({
            'name': name,
            'level': level,
            'error': error,
            'stackTrace': stackTrace,
          });
        },
      ).report(error, stackTrace, source: 'flutter');

      expect(
        logged,
        equals([
          {
            'name': 'pokedex.flutter',
            'level': 1000,
            'error': error,
            'stackTrace': stackTrace,
          },
        ]),
      );
    });

    test('AC-N5 writes with dart:developer by default', () {
      const reporter = DeveloperLogErrorReporter();

      expect(
        () => reporter.report(error, stackTrace, source: 'flutter'),
        returnsNormally,
      );
    });
  });

  group('installErrorReporting', () {
    late _RecordingErrorReporter reporter;

    setUp(() {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      addTearDown(() {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        Bloc.observer = blocObserver;
      });
      reporter = _RecordingErrorReporter();
      installErrorReporting(reporter);
    });

    test('AC-N5 an error of the Flutter framework reaches the reporter', () {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );

      expect(
        reporter.reports,
        equals([(error: error, stackTrace: stackTrace, source: 'flutter')]),
      );
    });

    test('AC-N5 a Flutter error without stack trace reaches the reporter', () {
      FlutterError.reportError(FlutterErrorDetails(exception: error));

      expect(
        reporter.reports,
        equals([
          (error: error, stackTrace: StackTrace.empty, source: 'flutter'),
        ]),
      );
    });

    test('AC-N5 an error of the platform reaches the reporter', () {
      final handled = PlatformDispatcher.instance.onError?.call(
        error,
        stackTrace,
      );

      expect(handled, isTrue);
      expect(
        reporter.reports,
        equals([(error: error, stackTrace: stackTrace, source: 'platform')]),
      );
    });

    test('AC-N5 an error of a Cubit reaches the reporter', () async {
      final cubit = _FailingCubit();
      addTearDown(cubit.close);

      cubit.fail(error, stackTrace);

      expect(
        reporter.reports,
        equals([
          (error: error, stackTrace: stackTrace, source: 'bloc._FailingCubit'),
        ]),
      );
    });
  });
}
