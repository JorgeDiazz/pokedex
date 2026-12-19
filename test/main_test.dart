import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex/app/view/pokedex_page.dart';
import 'package:pokedex/main.dart' as app;
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The channels of the plugins that the app starts with. Without a device
/// nothing answers them, so the test answers as a phone with Wi-Fi would.
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
const _connectivityStatus = MethodChannel(
  'dev.fluttercommunity.plus/connectivity_status',
);

void main() {
  group('main', () {
    late Directory documents;

    setUp(() => documents = Directory.systemTemp.createTempSync('main_test'));

    tearDown(() => documents.deleteSync(recursive: true));

    testWidgets('AC-R1 starts the app without any configuration', (
      tester,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(_pathProvider, (_) async => documents.path)
        ..setMockMethodCallHandler(_connectivity, (_) async => <String>['wifi'])
        ..setMockMethodCallHandler(_connectivityStatus, (_) async => null);
      addTearDown(() {
        for (final channel in [
          _pathProvider,
          _connectivity,
          _connectivityStatus,
        ]) {
          messenger.setMockMethodCallHandler(channel, null);
        }
      });
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;
      addTearDown(() {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        Bloc.observer = blocObserver;
      });

      // The database opens on a thread of its own, so the app starts in
      // real time, out of the fake time of the test.
      await tester.runAsync(() async {
        app.main();
        for (var turn = 0; turn < 500; turn++) {
          if (find.byType(App).evaluate().isNotEmpty) break;
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();

      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(PokedexView), findsOneWidget);
      expect(File('${documents.path}/pokedex.sqlite').existsSync(), isTrue);
      expect(
        tester.element(find.byType(PokedexPage)).read<StorageStatus>(),
        equals(StorageStatus.persistent),
      );

      // The list watches the database from the start: taking the app down
      // ends that watch, and drift ends it on a timer.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  });
}
