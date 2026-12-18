import 'dart:async';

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

/// Replaces the console for the running test and returns what it receives.
List<String> _recordConsole() {
  final console = <String>[];
  final original = debugPrint;
  addTearDown(() => debugPrint = original);
  debugPrint = (message, {wrapWidth}) => console.add(message ?? '');
  return console;
}

void main() {
  final error = StateError('boom');
  final stackTrace = StackTrace.current;

  group(ConsoleErrorReporter, () {
    test('AC-N5 writes the source, the error and its stack to the console', () {
      final console = _recordConsole();

      const ConsoleErrorReporter().report(
        error,
        stackTrace,
        source: 'platform',
      );

      expect(
        console,
        equals(['Uncaught error (platform): Bad state: boom\n$stackTrace']),
      );
    });

    test('AC-N5 does not repeat the errors that Flutter already wrote', () {
      final console = _recordConsole();

      const ConsoleErrorReporter().report(error, stackTrace, source: 'flutter');

      expect(console, isEmpty);
    });
  });

  group('installErrorReporting', () {
    late List<String> console;

    setUp(() {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      addTearDown(() {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        Bloc.observer = blocObserver;
      });
      FlutterError.resetErrorCount();
      console = _recordConsole();
    });

    group('with any reporter', () {
      late _RecordingErrorReporter reporter;

      setUp(() {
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

      test('AC-N5 a Flutter error without stack reaches the reporter', () {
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

      test('AC-N5 an error of a Cubit reaches the reporter', () {
        final cubit = _FailingCubit();
        addTearDown(cubit.close);

        cubit.fail(error, stackTrace);

        expect(
          reporter.reports,
          equals([
            (
              error: error,
              stackTrace: stackTrace,
              source: 'bloc._FailingCubit',
            ),
          ]),
        );
      });
    });

    group('with $ConsoleErrorReporter', () {
      Iterable<String> written() =>
          console.where((message) => message.contains('Bad state: boom'));

      setUp(() => installErrorReporting(const ConsoleErrorReporter()));

      test('AC-N5 Flutter still writes its own errors, and only once', () {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );

        expect(written(), hasLength(1));
      });

      test('AC-N5 an error of the platform is written to the console', () {
        PlatformDispatcher.instance.onError?.call(error, stackTrace);

        expect(written(), hasLength(1));
        expect(written().single, contains('(platform)'));
        expect(written().single, contains('$stackTrace'));
      });

      test('AC-N5 an error of a Cubit is written to the console', () {
        final cubit = _FailingCubit();
        addTearDown(cubit.close);

        cubit.fail(error, stackTrace);

        expect(written(), hasLength(1));
        expect(written().single, contains('(bloc._FailingCubit)'));
      });
    });
  });

  group('runWithErrorReporting', () {
    void throwLater() =>
        scheduleMicrotask(() => Error.throwWithStackTrace(error, stackTrace));

    setUp(() {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      addTearDown(() {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        Bloc.observer = blocObserver;
      });
    });

    test('AC-N5 an error that nothing awaits reaches the reporter', () async {
      final reporter = _RecordingErrorReporter();

      runWithErrorReporting(reporter, throwLater);
      await pumpEventQueue();

      expect(
        reporter.reports,
        equals([(error: error, stackTrace: stackTrace, source: 'zone')]),
      );
    });

    test(
      'AC-N5 an error that nothing awaits is written to the console',
      () async {
        final console = _recordConsole();

        runWithErrorReporting(const ConsoleErrorReporter(), throwLater);
        await pumpEventQueue();

        expect(
          console,
          equals(['Uncaught error (zone): Bad state: boom\n$stackTrace']),
        );
      },
    );

    test('AC-N5 installs the reporter of the other sources too', () {
      final reporter = _RecordingErrorReporter();

      runWithErrorReporting(reporter, () {});
      PlatformDispatcher.instance.onError?.call(error, stackTrace);

      expect(reporter.reports.single.source, equals('platform'));
    });
  });
}
