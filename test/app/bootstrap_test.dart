import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/bootstrap.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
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
    testWidgets('AC-N5 installs the reporter before it starts the app', (
      tester,
    ) async {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      final reporter = _RecordingErrorReporter();

      bootstrap(reporter: reporter);
      await tester.pump();
      final sourcesWhileStarting = [...reporter.sources];
      PlatformDispatcher.instance.onError?.call(
        StateError(''),
        StackTrace.empty,
      );
      FlutterError.onError = flutterOnError;
      PlatformDispatcher.instance.onError = platformOnError;
      Bloc.observer = blocObserver;

      expect(sourcesWhileStarting, isEmpty);
      expect(reporter.sources, equals(['platform']));
      expect(find.byType(PokedexPage), findsOneWidget);
    });
  });
}
