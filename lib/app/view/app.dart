import 'package:app_ui/app_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_scope.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/app/view/not_found_page.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex/l10n/l10n.dart';

/// The root of the app: its dependencies, translations, themes and routes.
class App extends StatefulWidget {
  /// Creates the root of the app over [dependencies].
  const new({required this.dependencies, super.key});

  /// What the app is built on.
  final Dependencies dependencies;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _router = GoRouter(
    routes: $appRoutes,
    errorPageBuilder: (context, state) => NoTransitionPage<void>(
      child: NotFoundPage(asked: state.uri.pathSegments.lastOrNull ?? ''),
    ),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    dependencies: widget.dependencies,
    child: MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      // The notices of the connection and of the storage go over every
      // screen. Above the screens there is no Material yet to give their
      // text its style.
      builder: (context, child) => Material(
        type: MaterialType.transparency,
        child: ConnectionBanner(child: child!),
      ),
    ),
  );
}
