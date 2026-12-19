import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Name of the app, shown as the home screen title and as the browser tab title.
  ///
  /// In en, this message translates to:
  /// **'Pokédex'**
  String get appTitle;

  /// Line under the title of the list: how many Pokémon there are and how many of them were opened, which are the ones saved for offline use.
  ///
  /// In en, this message translates to:
  /// **'{total} Pokémon · {opened} of {total} opened'**
  String pokedexCounter(int total, int opened);

  /// Line under the title of the list while the total of Pokémon is not known yet.
  ///
  /// In en, this message translates to:
  /// **'National index'**
  String get pokedexCounterUnknown;

  /// Screen reader label of the button that asks for the first page of the list again.
  ///
  /// In en, this message translates to:
  /// **'Refresh the list'**
  String get refreshList;

  /// Status that shows when a load takes longer than a second.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// Foot of the list while the next page loads: the positions it brings and the total.
  ///
  /// In en, this message translates to:
  /// **'Loading {from}–{to} of {total}'**
  String loadingPage(int from, int to, int total);

  /// Button that tries again what failed.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Foot of the list once every page is loaded, next to the number of Pokémon.
  ///
  /// In en, this message translates to:
  /// **'End of the list'**
  String get listEnd;

  /// Foot of the list when a page after the first failed, with the reason.
  ///
  /// In en, this message translates to:
  /// **'The next page could not be loaded. {reason}'**
  String nextPageFailed(String reason);

  /// Foot of the list when the saved pages ended and there is no connection to load more.
  ///
  /// In en, this message translates to:
  /// **'A connection is needed to load more.'**
  String get nextPageNeedsConnection;

  /// Note under the title of the list when a refresh failed. The list keeps what it showed.
  ///
  /// In en, this message translates to:
  /// **'The list could not be refreshed. {reason}'**
  String refreshFailed(String reason);

  /// Title of the state of a first page that failed with nothing saved.
  ///
  /// In en, this message translates to:
  /// **'We could not load the Pokédex'**
  String get listFailureTitle;

  /// Text of the state of a first page that failed: the reason and what to do.
  ///
  /// In en, this message translates to:
  /// **'{reason} Try again in a moment.'**
  String listFailureBody(String reason);

  /// Title of the state of a list with nothing to show.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get listEmptyTitle;

  /// Text of the empty state when there is no connection and nothing saved: the first time the app opens offline.
  ///
  /// In en, this message translates to:
  /// **'There is no connection and this device has no saved data yet. Connect and try again.'**
  String get listEmptyOffline;

  /// Text of the empty state without connection while the storage is temporary: it promises nothing saved.
  ///
  /// In en, this message translates to:
  /// **'There is no connection, and this device cannot keep data right now. Connect and try again.'**
  String get listEmptyOfflineTemporary;

  /// Text of the empty state when PokéAPI answered with no results.
  ///
  /// In en, this message translates to:
  /// **'PokéAPI sent no Pokémon. Try again in a while.'**
  String get listEmptyNoResults;

  /// Reason of a request that got no answer.
  ///
  /// In en, this message translates to:
  /// **'There is no internet connection.'**
  String get failureNoConnection;

  /// Reason of a request that ran out of time.
  ///
  /// In en, this message translates to:
  /// **'The server took more than 10 seconds to answer.'**
  String get failureTimeout;

  /// Reason of a request for something that does not exist.
  ///
  /// In en, this message translates to:
  /// **'PokéAPI has nothing at that address.'**
  String get failureNotFound;

  /// Reason of a request that the server did not fulfil.
  ///
  /// In en, this message translates to:
  /// **'The server answered with an error.'**
  String get failureServer;

  /// Reason of an answer that could not be understood.
  ///
  /// In en, this message translates to:
  /// **'The answer is not in the expected format.'**
  String get failureUnexpected;

  /// The number of a Pokémon as it is shown, with its digits already padded, like #0025.
  ///
  /// In en, this message translates to:
  /// **'#{number}'**
  String pokemonNumber(String number);

  /// What a screen reader says of a row of the list.
  ///
  /// In en, this message translates to:
  /// **'{name}, number {number}'**
  String entryLabel(String name, int number);

  /// What a screen reader says of a row whose detail is saved for offline use.
  ///
  /// In en, this message translates to:
  /// **'{name}, number {number}, saved'**
  String entryLabelSaved(String name, int number);

  /// Sign drawn in place of an image that does not exist or failed.
  ///
  /// In en, this message translates to:
  /// **'?'**
  String get missingImage;

  /// Notice over the screens while there is no connection.
  ///
  /// In en, this message translates to:
  /// **'No connection · showing saved data'**
  String get connectionLost;

  /// What screen readers hear when the connection comes back.
  ///
  /// In en, this message translates to:
  /// **'Connection restored'**
  String get connectionBack;

  /// Notice over the screens without connection while the storage is temporary: what shows lives only until the app closes.
  ///
  /// In en, this message translates to:
  /// **'No connection · showing what you opened in this session'**
  String get connectionLostTemporary;

  /// Notice over the screens while the storage of the device could not open and the data lives in memory.
  ///
  /// In en, this message translates to:
  /// **'This device cannot keep data · nothing is kept after you close the app'**
  String get storageTemporary;

  /// Small line at the top of the cover of the right pane, while no Pokémon is selected.
  ///
  /// In en, this message translates to:
  /// **'National index'**
  String get coverKicker;

  /// Small line at the top of the cover while it previews the row under the pointer or with the focus.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get coverPreview;

  /// Invitation of the cover of the right pane, while no Pokémon is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose a Pokémon'**
  String get coverTitle;

  /// Last number of the range on the cover while the total of Pokémon is not known yet: four dots in place of its digits.
  ///
  /// In en, this message translates to:
  /// **'····'**
  String get coverTotalUnknown;

  /// What the Tab and arrow keys do, in the keyboard hints of the cover.
  ///
  /// In en, this message translates to:
  /// **'browse'**
  String get coverBrowse;

  /// What the Enter key does, in the keyboard hints of the cover.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get coverOpen;

  /// What the Escape key does, in the keyboard hints of the cover.
  ///
  /// In en, this message translates to:
  /// **'close'**
  String get coverClose;

  /// The Tab key, as written on its cap in the keyboard hints.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get keyTab;

  /// The up arrow key, as drawn on its cap in the keyboard hints.
  ///
  /// In en, this message translates to:
  /// **'↑'**
  String get keyUp;

  /// The down arrow key, as drawn on its cap in the keyboard hints.
  ///
  /// In en, this message translates to:
  /// **'↓'**
  String get keyDown;

  /// The Enter key, as written on its cap in the keyboard hints.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get keyEnter;

  /// The Escape key, as written on its cap in the keyboard hints.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get keyEscape;

  /// Button and link that leave a detail for the list.
  ///
  /// In en, this message translates to:
  /// **'Back to the list'**
  String get backToList;

  /// Heading of the types of a Pokémon.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typesLabel;

  /// Heading of the height of a Pokémon.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get heightLabel;

  /// Heading of the weight of a Pokémon.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weightLabel;

  /// Unit after the height.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get metersUnit;

  /// Unit after the weight.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kilogramsUnit;

  /// Heading of the abilities of a Pokémon.
  ///
  /// In en, this message translates to:
  /// **'Abilities'**
  String get abilitiesLabel;

  /// Tag next to the hidden ability of a Pokémon, the one PokéAPI marks with is_hidden.
  ///
  /// In en, this message translates to:
  /// **'hidden'**
  String get hiddenAbility;

  /// Heading of the six base stats.
  ///
  /// In en, this message translates to:
  /// **'Base stats'**
  String get statsLabel;

  /// What a screen reader says of the switch between bars and radar.
  ///
  /// In en, this message translates to:
  /// **'View of the stats'**
  String get statsViewLabel;

  /// Option of the switch that shows the stats as bars.
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get statsBars;

  /// Option of the switch that shows the stats as a radar.
  ///
  /// In en, this message translates to:
  /// **'Radar'**
  String get statsRadar;

  /// The stat hp.
  ///
  /// In en, this message translates to:
  /// **'HP'**
  String get statHp;

  /// The stat attack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get statAttack;

  /// The stat defense.
  ///
  /// In en, this message translates to:
  /// **'Defense'**
  String get statDefense;

  /// The stat special-attack.
  ///
  /// In en, this message translates to:
  /// **'Special attack'**
  String get statSpecialAttack;

  /// The stat special-defense.
  ///
  /// In en, this message translates to:
  /// **'Special defense'**
  String get statSpecialDefense;

  /// The stat speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get statSpeed;

  /// What a screen reader says of the bar of a stat.
  ///
  /// In en, this message translates to:
  /// **'{stat}, {value} of {maximum}'**
  String statBarLabel(String stat, int value, int maximum);

  /// What a screen reader says of an axis of the radar.
  ///
  /// In en, this message translates to:
  /// **'{stat}, {value}'**
  String radarAxisLabel(String stat, int value);

  /// What a screen reader says of an axis of the radar whose value goes past the outer ring.
  ///
  /// In en, this message translates to:
  /// **'{stat}, {value}, past the scale'**
  String radarAxisOverLabel(String stat, int value);

  /// Word before the sum of the stats.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get statsTotal;

  /// What a screen reader says of the sum of the stats.
  ///
  /// In en, this message translates to:
  /// **'Total, {total}'**
  String statsTotalLabel(int total);

  /// What a screen reader says of the button that explains the scale of the radar.
  ///
  /// In en, this message translates to:
  /// **'How to read the radar'**
  String get radarInfo;

  /// Title of the explanation of the scale of the radar.
  ///
  /// In en, this message translates to:
  /// **'Radar scale'**
  String get radarScaleTitle;

  /// The inner ring of the radar, in its explanation.
  ///
  /// In en, this message translates to:
  /// **'inner line'**
  String get radarInnerRing;

  /// The middle ring of the radar, in its explanation.
  ///
  /// In en, this message translates to:
  /// **'middle line'**
  String get radarMiddleRing;

  /// The outer ring of the radar, in its explanation.
  ///
  /// In en, this message translates to:
  /// **'edge'**
  String get radarOuterRing;

  /// Note next to the info button when a value goes past the outer ring of the radar.
  ///
  /// In en, this message translates to:
  /// **'past {ring}'**
  String radarOverScale(int ring);

  /// What a screen reader says of the large image of a Pokémon.
  ///
  /// In en, this message translates to:
  /// **'Official artwork of {name}'**
  String artworkLabel(String name);

  /// Title of the state of a detail whose request failed.
  ///
  /// In en, this message translates to:
  /// **'We could not load this Pokémon'**
  String get detailFailureTitle;

  /// Title of the state of a detail that is not saved, without connection.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get detailOfflineTitle;

  /// Text of the offline state of a detail whose name is known.
  ///
  /// In en, this message translates to:
  /// **'{name} is not saved on this device yet. The ones you opened carry a mark in the list.'**
  String detailOfflineBody(String name);

  /// Text of the offline state of a detail whose name is not known.
  ///
  /// In en, this message translates to:
  /// **'This Pokémon is not saved on this device yet. The ones you opened carry a mark in the list.'**
  String get detailOfflineBodyUnknown;

  /// Text of the offline state of a detail whose name is known, while the storage is temporary.
  ///
  /// In en, this message translates to:
  /// **'{name} was not opened in this session, and this device cannot keep data right now.'**
  String detailOfflineBodyTemporary(String name);

  /// Text of the offline state of a detail whose name is not known, while the storage is temporary.
  ///
  /// In en, this message translates to:
  /// **'This Pokémon was not opened in this session, and this device cannot keep data right now.'**
  String get detailOfflineBodyTemporaryUnknown;

  /// Title of the state of a number that no Pokémon has.
  ///
  /// In en, this message translates to:
  /// **'That Pokémon does not exist'**
  String get notFoundTitle;

  /// Text of the state of a number that no Pokémon has.
  ///
  /// In en, this message translates to:
  /// **'No entry in the index has that number.'**
  String get notFoundBody;

  /// The type normal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get typeNormal;

  /// The type fire.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get typeFire;

  /// The type water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get typeWater;

  /// The type electric.
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get typeElectric;

  /// The type grass.
  ///
  /// In en, this message translates to:
  /// **'Grass'**
  String get typeGrass;

  /// The type ice.
  ///
  /// In en, this message translates to:
  /// **'Ice'**
  String get typeIce;

  /// The type fighting.
  ///
  /// In en, this message translates to:
  /// **'Fighting'**
  String get typeFighting;

  /// The type poison.
  ///
  /// In en, this message translates to:
  /// **'Poison'**
  String get typePoison;

  /// The type ground.
  ///
  /// In en, this message translates to:
  /// **'Ground'**
  String get typeGround;

  /// The type flying.
  ///
  /// In en, this message translates to:
  /// **'Flying'**
  String get typeFlying;

  /// The type psychic.
  ///
  /// In en, this message translates to:
  /// **'Psychic'**
  String get typePsychic;

  /// The type bug.
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get typeBug;

  /// The type rock.
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get typeRock;

  /// The type ghost.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get typeGhost;

  /// The type dragon.
  ///
  /// In en, this message translates to:
  /// **'Dragon'**
  String get typeDragon;

  /// The type dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get typeDark;

  /// The type steel.
  ///
  /// In en, this message translates to:
  /// **'Steel'**
  String get typeSteel;

  /// The type fairy.
  ///
  /// In en, this message translates to:
  /// **'Fairy'**
  String get typeFairy;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
