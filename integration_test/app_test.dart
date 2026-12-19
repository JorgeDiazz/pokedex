import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pokedex/app/view/app.dart';

import 'helpers/driving.dart';
import 'helpers/fake_network.dart';

/// The rows of one page of the list.
const _pageSize = 20;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  group(App, () {
    testWidgets('AC-E10 opens the list, pages, opens a detail, goes back to '
        'the same place and keeps the saved data without a network', (
      tester,
    ) async {
      final network = FakeNetwork();
      await tester.launchApp(network);

      await tester.waitFor(tester.row(1));

      await tester.scrollListTo(tester.row(45));
      expect(network.answeredPages, containsAll(<int>[0, 20, 40]));

      final place = tester.getTopLeft(tester.row(45));
      await tester.tap(tester.row(45));
      await tester.waitFor(find.byType(StatBar), findsNWidgets(6));
      expect(network.answeredDetails, equals({45}));

      await tester.tapInDetail(tester.control(tester.l10n.statsRadar));
      await tester.waitFor(find.byType(StatRadar), findsOneWidget);
      await tester.tapInDetail(tester.control(tester.l10n.statsBars));
      await tester.waitFor(find.byType(StatRadar), findsNothing);
      expect(find.byType(StatBar), findsNWidgets(6));

      await tester.goBack();
      await tester.waitFor(tester.row(45), findsOneWidget);
      expect(tester.getTopLeft(tester.row(45)), equals(place));

      network.online = false;
      await tester.waitFor(tester.offlineNotice, findsOneWidget);
      expect(tester.row(45), findsOneWidget);

      await tester.tap(tester.row(45));
      await tester.waitFor(find.byType(StatBar), findsNWidgets(6));
      await tester.goBack();

      final saved = network.answeredPages.reduce((a, b) => a > b ? a : b);
      await tester.scrollListTo(
        tester.footer(tester.l10n.nextPageNeedsConnection),
      );
      expect(tester.row(saved + _pageSize + 1), findsNothing);

      network.online = true;
      await tester.waitFor(tester.offlineNotice, findsNothing);
      await tester.scrollListTo(tester.row(saved + _pageSize + 1));
    });
  });
}
