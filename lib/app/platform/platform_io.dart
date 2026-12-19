import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;

/// The HTTP client of Android and iOS.
///
/// The client of `dart:io` keeps no cache, so every request goes to the
/// network and the local database is the only cache (decision 0003).
http.Client createHttpClient() => http.Client();

/// A database in memory, for when the one of the device does not open.
QueryExecutor openMemoryDatabase() => NativeDatabase.memory();
