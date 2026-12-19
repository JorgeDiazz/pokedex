/// Whether what the app saves outlives it.
///
/// The local database is the only source of what the screens show (G-D7).
/// When the storage of the device cannot open, the app still works on a
/// database in memory, and the screens tell the user that nothing is kept
/// after the app closes (decision 0003).
enum StorageStatus {
  /// The database lives in the storage of the device and survives a restart.
  persistent,

  /// The database lives in memory: what it holds goes when the app closes.
  temporary,
}
