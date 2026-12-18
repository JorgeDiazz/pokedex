/// What the system reports about the network.
enum ConnectionStatus {
  /// The system reports a network. It may still have no way to the internet.
  online,

  /// The system reports no network at all.
  offline,
}

/// Watches what the system reports about the connection (AC-N4).
///
/// The report can be wrong, for example on a Wi-Fi without internet, so it
/// has only two uses: showing the notice of saved data (AC-O1) and, when it
/// goes from offline to online, making each screen ensure again what it
/// shows (AC-O10). It never decides whether a request is made: the result
/// of the request is what counts (G-D6).
///
/// The app implements it over a platform plugin, in `lib/app/`.
abstract interface class ConnectionMonitor {
  /// The status that the system reports, now and after every change.
  ///
  /// Every call returns a new stream for a single listener. It emits the
  /// current status as soon as it is known, and then every change. It never
  /// emits the same status twice in a row, so every event after the first
  /// is a change.
  ///
  /// The first event is not a change: a first [ConnectionStatus.online] is
  /// not the connection coming back. The connection comes back when
  /// [ConnectionStatus.online] follows [ConnectionStatus.offline].
  ///
  /// The stream emits no errors and does not close: the listener cancels
  /// its subscription.
  Stream<ConnectionStatus> watchStatus();
}
