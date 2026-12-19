import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The [ConnectionMonitor] over what `connectivity_plus` reports.
///
/// The system reports offline only when it has no network at all. Any
/// network counts as online, even one without a way to the internet: the
/// result of each request is what counts (AC-N4).
///
/// An error of the plugin is a defect, not a status. It reaches the
/// listener, and the Cubits send it to the single reporting point (AC-N5).
class ConnectivityMonitor implements ConnectionMonitor {
  /// Creates a monitor over [_connectivity], the plugin.
  const new(this._connectivity);

  final Connectivity _connectivity;

  @override
  Stream<ConnectionStatus> watchStatus() =>
      _reports().map(_statusOf).distinct();

  /// What the system reports now, and then every change.
  // ponytail: a change between the first report and the subscription to
  // the changes is lost. On Android and iOS the plugin reports the current
  // network as soon as it is listened to, which covers it.
  Stream<List<ConnectivityResult>> _reports() async* {
    yield await _connectivity.checkConnectivity();
    yield* _connectivity.onConnectivityChanged;
  }

  static ConnectionStatus _statusOf(List<ConnectivityResult> networks) =>
      networks.every((network) => network == ConnectivityResult.none)
      ? ConnectionStatus.offline
      : ConnectionStatus.online;
}
