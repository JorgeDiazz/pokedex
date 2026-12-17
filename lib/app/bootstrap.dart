import 'package:flutter/widgets.dart';
import 'package:pokedex/app/error_reporting.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Starts the app with every uncaught error sent to [reporter].
void bootstrap({ErrorReporter reporter = const DeveloperLogErrorReporter()}) {
  installErrorReporting(reporter);
  runApp(const App());
}
