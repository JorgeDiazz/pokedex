import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/bootstrap.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _RecordingErrorReporter implements ErrorReporter {
  final sources = <String>[];

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    sources.add(source);
  }
}

class _FakeConnectionMonitor implements ConnectionMonitor {
  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

class _FakePokemonRepository implements PokemonRepository {
  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  Stream<PokedexListing> watchPokedex() => const Stream.empty();

  /// The list asks for its first page as soon as it shows: the request
  /// never ends.
  @override
  Future<void> ensurePage(int page) => Completer<void>().future;

  @override
  Stream<PokemonDetail?> watchPokemon(int id) => const Stream.empty();

  @override
  Future<void> ensurePokemon(int id, {CancellationSignal? cancellation}) =>
      throw UnimplementedError();

  @override
  Future<Uint8List> loadImage(Uri url) => throw UnimplementedError();

  @override
  Future<void> refresh() => throw UnimplementedError();
}

void main() {
  group('bootstrap', () {
    late _RecordingErrorReporter reporter;
    late List<ErrorReporter> openedWith;
    late List<String> steps;

    setUp(() {
      reporter = _RecordingErrorReporter();
      openedWith = [];
      steps = [];
    });

    /// Starts the app over fakes and returns what puts back the handlers
    /// that the bootstrap replaces.
    ///
    /// Each test puts them back before it expects anything: a failure that
    /// finds them replaced leaves the test runner waiting forever.
    Future<void Function()> start(WidgetTester tester) async {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;

      bootstrap(
        reporter: reporter,
        binding: () {
          steps.add('binding');
          return WidgetsFlutterBinding.ensureInitialized();
        },
        dependencies: (reporter) async {
          steps.add('dependencies');
          openedWith.add(reporter);
          return Dependencies(
            repository: _FakePokemonRepository(),
            connectionMonitor: _FakeConnectionMonitor(),
            now: DateTime.now,
          );
        },
      );
      await tester.pump();
      return () {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        Bloc.observer = blocObserver;
      };
    }

    testWidgets('AC-N5 installs the reporter before it starts the app', (
      tester,
    ) async {
      final restore = await start(tester);
      final sourcesWhileStarting = [...reporter.sources];

      PlatformDispatcher.instance.onError?.call(
        StateError(''),
        StackTrace.empty,
      );
      restore();

      expect(sourcesWhileStarting, isEmpty);
      expect(reporter.sources, equals(['platform']));
      expect(find.byType(PokedexPage), findsOneWidget);
    });

    testWidgets('AC-N5 opens the dependencies with the reporter', (
      tester,
    ) async {
      (await start(tester))();

      expect(openedWith, equals([reporter]));
    });

    testWidgets('AC-R1 readies the binding before the plugins of the '
        'dependencies answer', (tester) async {
      (await start(tester))();

      expect(steps, equals(['binding', 'dependencies']));
    });
  });
}
