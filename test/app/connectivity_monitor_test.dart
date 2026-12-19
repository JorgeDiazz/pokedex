import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/connectivity_monitor.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Answers what the system reports, as the plugin would.
class _FakeConnectivity implements Connectivity {
  new(this.current);

  /// What [checkConnectivity] answers.
  List<ConnectivityResult> current;

  /// What [onConnectivityChanged] delivers. The stream of the plugin is a
  /// broadcast one too.
  final changes = StreamController<List<ConnectivityResult>>.broadcast(
    sync: true,
  );

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

void main() {
  group(ConnectivityMonitor, () {
    late _FakeConnectivity connectivity;

    setUp(() => connectivity = _FakeConnectivity([ConnectivityResult.wifi]));

    /// What [ConnectivityMonitor.watchStatus] emitted once [reports] were
    /// delivered after the current status.
    Future<List<ConnectionStatus>> statusesAfter(
      List<List<ConnectivityResult>> reports,
    ) async {
      final statuses = <ConnectionStatus>[];
      final subscription = ConnectivityMonitor(connectivity)
          .watchStatus()
          .listen(statuses.add);
      await pumpEventQueue();
      reports.forEach(connectivity.changes.add);
      await pumpEventQueue();
      await subscription.cancel();
      return statuses;
    }

    group('watchStatus', () {
      test('AC-O1 emits offline first when the system reports no network', () {
        connectivity.current = [ConnectivityResult.none];

        expect(
          ConnectivityMonitor(connectivity).watchStatus(),
          emits(ConnectionStatus.offline),
        );
      });

      test('AC-N4 emits online first when the system reports any network', () {
        for (final network in [
          ConnectivityResult.wifi,
          ConnectivityResult.mobile,
          ConnectivityResult.ethernet,
          ConnectivityResult.vpn,
          ConnectivityResult.bluetooth,
          ConnectivityResult.other,
        ]) {
          connectivity.current = [network];

          expect(
            ConnectivityMonitor(connectivity).watchStatus(),
            emits(ConnectionStatus.online),
            reason: '$network',
          );
        }
      });

      test('AC-N4 emits online when any network is reported, even next to '
          'none', () {
        connectivity.current = [
          ConnectivityResult.none,
          ConnectivityResult.vpn,
        ];

        expect(
          ConnectivityMonitor(connectivity).watchStatus(),
          emits(ConnectionStatus.online),
        );
      });

      test('AC-O1 emits offline when the network goes away', () async {
        final statuses = await statusesAfter([
          [ConnectivityResult.none],
        ]);

        expect(
          statuses,
          equals([ConnectionStatus.online, ConnectionStatus.offline]),
        );
      });

      test('AC-O10 emits online when the network comes back', () async {
        connectivity.current = [ConnectivityResult.none];

        final statuses = await statusesAfter([
          [ConnectivityResult.mobile],
        ]);

        expect(
          statuses,
          equals([ConnectionStatus.offline, ConnectionStatus.online]),
        );
      });

      test('AC-O10 never emits the same status twice in a row', () async {
        final statuses = await statusesAfter([
          [ConnectivityResult.wifi],
          [ConnectivityResult.mobile],
          [ConnectivityResult.wifi, ConnectivityResult.mobile],
          [ConnectivityResult.none],
          [ConnectivityResult.none],
          [ConnectivityResult.ethernet],
        ]);

        expect(
          statuses,
          equals([
            ConnectionStatus.online,
            ConnectionStatus.offline,
            ConnectionStatus.online,
          ]),
        );
      });

      test('AC-O10 gives every call a stream of its own that starts with '
          'the current status', () async {
        final monitor = ConnectivityMonitor(connectivity);
        final first = await monitor.watchStatus().first;
        connectivity.current = [ConnectivityResult.none];

        final second = await monitor.watchStatus().first;

        expect([
          first,
          second,
        ], equals([ConnectionStatus.online, ConnectionStatus.offline]));
      });
    });
  });
}
