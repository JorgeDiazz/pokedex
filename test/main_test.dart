import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/main.dart' as app;

void main() {
  group('main', () {
    testWidgets('AC-R1 starts the app without any configuration', (
      tester,
    ) async {
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final blocObserver = Bloc.observer;

      app.main();
      await tester.pump();
      FlutterError.onError = flutterOnError;
      PlatformDispatcher.instance.onError = platformOnError;
      Bloc.observer = blocObserver;

      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.widgetWithText(AppBar, 'Pokédex'), findsOneWidget);
    });
  });
}
