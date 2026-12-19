import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/error_reporting.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Starts the app with every uncaught error sent to [reporter].
///
/// [binding] readies Flutter, without which no plugin answers, and then
/// [dependencies] opens what the app is built on, with the same reporter.
/// The launch screen of the platform stays until they are open.
///
/// On web the URLs are paths, without `#` (decision 0006).
void bootstrap({
  ErrorReporter reporter = const ConsoleErrorReporter(),
  WidgetsBinding Function() binding = WidgetsFlutterBinding.ensureInitialized,
  Future<Dependencies> Function(ErrorReporter reporter) dependencies =
      Dependencies.open,
}) {
  runWithErrorReporting(reporter, () async {
    usePathUrlStrategy();
    binding();
    runApp(App(dependencies: await dependencies(reporter)));
  });
}
