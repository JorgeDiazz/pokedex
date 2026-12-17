import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/main.dart' as app;

void main() {
  group('main', () {
    testWidgets('AC-R1 starts the app without any configuration', (
      tester,
    ) async {
      app.main();
      await tester.pump();

      expect(find.byType(SizedBox), findsOneWidget);
    });
  });
}
