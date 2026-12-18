import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:pokedex/app/error_reporting.dart';
import 'package:pokedex/app/view/app.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Starts the app with every uncaught error sent to [reporter].
///
/// On web the URLs are paths, without `#` (decision 0006).
void bootstrap({ErrorReporter reporter = const ConsoleErrorReporter()}) {
  runWithErrorReporting(reporter, () {
    usePathUrlStrategy();
    runApp(const App());
  });
}
