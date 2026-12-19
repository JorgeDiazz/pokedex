// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String pokedexCounter(int total, int opened) {
    return '$total Pokémon · $opened of $total opened';
  }

  @override
  String get pokedexCounterUnknown => 'National index';

  @override
  String get refreshList => 'Refresh the list';

  @override
  String get loading => 'Loading…';

  @override
  String loadingPage(int from, int to, int total) {
    return 'Loading $from–$to of $total';
  }

  @override
  String get retry => 'Retry';

  @override
  String get listEnd => 'End of the list';

  @override
  String nextPageFailed(String reason) {
    return 'The next page could not be loaded. $reason';
  }

  @override
  String get nextPageNeedsConnection => 'A connection is needed to load more.';

  @override
  String refreshFailed(String reason) {
    return 'The list could not be refreshed. $reason';
  }

  @override
  String get listFailureTitle => 'We could not load the Pokédex';

  @override
  String listFailureBody(String reason) {
    return '$reason Try again in a moment.';
  }

  @override
  String get listEmptyTitle => 'Nothing here yet';

  @override
  String get listEmptyOffline =>
      'There is no connection and this device has no saved data yet. Connect and try again.';

  @override
  String get listEmptyOfflineTemporary =>
      'There is no connection, and this device cannot keep data right now. Connect and try again.';

  @override
  String get listEmptyNoResults =>
      'PokéAPI sent no Pokémon. Try again in a while.';

  @override
  String get failureNoConnection => 'There is no internet connection.';

  @override
  String get failureTimeout =>
      'The server took more than 10 seconds to answer.';

  @override
  String get failureNotFound => 'PokéAPI has nothing at that address.';

  @override
  String get failureServer => 'The server answered with an error.';

  @override
  String get failureUnexpected => 'The answer is not in the expected format.';

  @override
  String pokemonNumber(String number) {
    return '#$number';
  }

  @override
  String entryLabel(String name, int number) {
    return '$name, number $number';
  }

  @override
  String entryLabelSaved(String name, int number) {
    return '$name, number $number, saved';
  }

  @override
  String get missingImage => '?';

  @override
  String get connectionLost => 'No connection · showing saved data';

  @override
  String get connectionBack => 'Connection restored';

  @override
  String get connectionLostTemporary =>
      'No connection · showing what you opened in this session';

  @override
  String get storageTemporary =>
      'This device cannot keep data · nothing is kept after you close the app';

  @override
  String get coverKicker => 'National index';

  @override
  String get coverPreview => 'Preview';

  @override
  String get coverTitle => 'Choose a Pokémon';

  @override
  String get coverTotalUnknown => '····';

  @override
  String get coverBrowse => 'browse';

  @override
  String get coverOpen => 'open';

  @override
  String get coverClose => 'close';

  @override
  String get keyTab => 'Tab';

  @override
  String get keyUp => '↑';

  @override
  String get keyDown => '↓';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyEscape => 'Esc';

  @override
  String get backToList => 'Back to the list';

  @override
  String get typesLabel => 'Type';

  @override
  String get heightLabel => 'Height';

  @override
  String get weightLabel => 'Weight';

  @override
  String get metersUnit => 'm';

  @override
  String get kilogramsUnit => 'kg';

  @override
  String get abilitiesLabel => 'Abilities';

  @override
  String get hiddenAbility => 'hidden';

  @override
  String get statsLabel => 'Base stats';

  @override
  String get statsViewLabel => 'View of the stats';

  @override
  String get statsBars => 'Bars';

  @override
  String get statsRadar => 'Radar';

  @override
  String get statHp => 'HP';

  @override
  String get statAttack => 'Attack';

  @override
  String get statDefense => 'Defense';

  @override
  String get statSpecialAttack => 'Special attack';

  @override
  String get statSpecialDefense => 'Special defense';

  @override
  String get statSpeed => 'Speed';

  @override
  String statBarLabel(String stat, int value, int maximum) {
    return '$stat, $value of $maximum';
  }

  @override
  String radarAxisLabel(String stat, int value) {
    return '$stat, $value';
  }

  @override
  String radarAxisOverLabel(String stat, int value) {
    return '$stat, $value, past the scale';
  }

  @override
  String get statsTotal => 'Total';

  @override
  String statsTotalLabel(int total) {
    return 'Total, $total';
  }

  @override
  String get radarInfo => 'How to read the radar';

  @override
  String get radarScaleTitle => 'Radar scale';

  @override
  String get radarInnerRing => 'inner line';

  @override
  String get radarMiddleRing => 'middle line';

  @override
  String get radarOuterRing => 'edge';

  @override
  String radarOverScale(int ring) {
    return 'past $ring';
  }

  @override
  String artworkLabel(String name) {
    return 'Official artwork of $name';
  }

  @override
  String get detailFailureTitle => 'We could not load this Pokémon';

  @override
  String get detailOfflineTitle => 'No connection';

  @override
  String detailOfflineBody(String name) {
    return '$name is not saved on this device yet. The ones you opened carry a mark in the list.';
  }

  @override
  String get detailOfflineBodyUnknown =>
      'This Pokémon is not saved on this device yet. The ones you opened carry a mark in the list.';

  @override
  String detailOfflineBodyTemporary(String name) {
    return '$name was not opened in this session, and this device cannot keep data right now.';
  }

  @override
  String get detailOfflineBodyTemporaryUnknown =>
      'This Pokémon was not opened in this session, and this device cannot keep data right now.';

  @override
  String get notFoundTitle => 'That Pokémon does not exist';

  @override
  String get notFoundBody => 'No entry in the index has that number.';

  @override
  String get typeNormal => 'Normal';

  @override
  String get typeFire => 'Fire';

  @override
  String get typeWater => 'Water';

  @override
  String get typeElectric => 'Electric';

  @override
  String get typeGrass => 'Grass';

  @override
  String get typeIce => 'Ice';

  @override
  String get typeFighting => 'Fighting';

  @override
  String get typePoison => 'Poison';

  @override
  String get typeGround => 'Ground';

  @override
  String get typeFlying => 'Flying';

  @override
  String get typePsychic => 'Psychic';

  @override
  String get typeBug => 'Bug';

  @override
  String get typeRock => 'Rock';

  @override
  String get typeGhost => 'Ghost';

  @override
  String get typeDragon => 'Dragon';

  @override
  String get typeDark => 'Dark';

  @override
  String get typeSteel => 'Steel';

  @override
  String get typeFairy => 'Fairy';
}
