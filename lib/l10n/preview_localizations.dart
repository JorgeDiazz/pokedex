import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';

/// The translations of the app for the Widget Previewer, in Spanish, the
/// language the design was approved in (AC-E7).
PreviewLocalizationsData previewLocalizations() =>
    const PreviewLocalizationsData(
      locale: Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
