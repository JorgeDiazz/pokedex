import 'package:flutter/widgets.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';

export 'package:pokedex/l10n/gen/app_localizations.dart';

/// Shorthand to read the translations from a [BuildContext].
extension AppLocalizationsX on BuildContext {
  /// The translations for the locale of this context.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
