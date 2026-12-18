import 'package:drift/drift.dart';

/// Saves a moment as the milliseconds since the epoch.
///
/// The date columns of drift keep whole seconds, which would make a page
/// stale up to a second early and leave two writes of the same second
/// without an order.
class EpochMilliseconds extends TypeConverter<DateTime, int> {
  /// Creates the converter of a date column.
  const new();

  @override
  DateTime fromSql(int fromDb) => DateTime.fromMillisecondsSinceEpoch(fromDb);

  @override
  int toSql(DateTime value) => value.millisecondsSinceEpoch;
}
