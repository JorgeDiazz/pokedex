import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/bootstrap.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _RecordingErrorReporter implements ErrorReporter {
  final sources = <String>[];

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    sources.add(source);
  }
}

void main() {
  group('bootstrap', () {
    testWidgets('AC-N5 installs the reporter and starts the $App', (
      tester,
    ) async {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      final reporter = _RecordingErrorReporter();

      bootstrap(reporter: reporter);
      await tester.pump();
      FlutterError.reportError(FlutterErrorDetails(exception: StateError('')));
      FlutterError.onError = flutterOnError;
      PlatformDispatcher.instance.onError = platformOnError;
      Bloc.observer = blocObserver;

      expect(reporter.sources, equals(['flutter']));
      expect(find.byType(App), findsOneWidget);
    });
  });
}
