// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String pokedexCounter(int total, int opened) {
    return '$total Pokémon · $opened de $total abiertos';
  }

  @override
  String get pokedexCounterUnknown => 'Índice nacional';

  @override
  String get refreshList => 'Actualizar lista';

  @override
  String get loading => 'Cargando…';

  @override
  String loadingPage(int from, int to, int total) {
    return 'Cargando $from–$to de $total';
  }

  @override
  String get retry => 'Reintentar';

  @override
  String get listEnd => 'Fin de la lista';

  @override
  String nextPageFailed(String reason) {
    return 'No se pudo cargar la página siguiente. $reason';
  }

  @override
  String get nextPageNeedsConnection => 'Hace falta conexión para cargar más.';

  @override
  String refreshFailed(String reason) {
    return 'No se pudo actualizar la lista. $reason';
  }

  @override
  String get listFailureTitle => 'No pudimos cargar la Pokédex';

  @override
  String listFailureBody(String reason) {
    return '$reason Vuelve a intentarlo en un momento.';
  }

  @override
  String get listEmptyTitle => 'Aquí todavía no hay nada';

  @override
  String get listEmptyOffline =>
      'No hay conexión y este dispositivo aún no tiene datos guardados. Conéctate y vuelve a intentarlo.';

  @override
  String get listEmptyOfflineTemporary =>
      'No hay conexión, y este dispositivo no puede guardar datos ahora. Conéctate y vuelve a intentarlo.';

  @override
  String get listEmptyNoResults =>
      'PokéAPI no envió ningún Pokémon. Vuelve a intentarlo más tarde.';

  @override
  String get failureNoConnection => 'No hay conexión a internet.';

  @override
  String get failureTimeout =>
      'El servidor tardó más de 10 segundos en responder.';

  @override
  String get failureNotFound => 'PokéAPI no tiene nada en esa dirección.';

  @override
  String get failureServer => 'El servidor respondió con un error.';

  @override
  String get failureUnexpected => 'La respuesta no tiene el formato esperado.';

  @override
  String pokemonNumber(String number) {
    return '#$number';
  }

  @override
  String entryLabel(String name, int number) {
    return '$name, número $number';
  }

  @override
  String entryLabelSaved(String name, int number) {
    return '$name, número $number, guardado';
  }

  @override
  String get missingImage => '?';

  @override
  String get connectionLost => 'Sin conexión · mostrando datos guardados';

  @override
  String get connectionBack => 'Conexión restablecida';

  @override
  String get connectionLostTemporary =>
      'Sin conexión · se muestra lo que abriste en esta sesión';

  @override
  String get storageTemporary =>
      'Este dispositivo no puede guardar datos · nada se conserva al cerrar la app';

  @override
  String get coverKicker => 'Índice nacional';

  @override
  String get coverPreview => 'Vista previa';

  @override
  String get coverTitle => 'Elige un Pokémon';

  @override
  String get coverTotalUnknown => '····';

  @override
  String get coverBrowse => 'recorrer';

  @override
  String get coverOpen => 'abrir';

  @override
  String get coverClose => 'cerrar';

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
  String get backToList => 'Volver al listado';

  @override
  String get typesLabel => 'Tipo';

  @override
  String get heightLabel => 'Altura';

  @override
  String get weightLabel => 'Peso';

  @override
  String get metersUnit => 'm';

  @override
  String get kilogramsUnit => 'kg';

  @override
  String get abilitiesLabel => 'Habilidades';

  @override
  String get hiddenAbility => 'oculta';

  @override
  String get statsLabel => 'Estadísticas base';

  @override
  String get statsViewLabel => 'Vista de las estadísticas';

  @override
  String get statsBars => 'Barras';

  @override
  String get statsRadar => 'Radar';

  @override
  String get statHp => 'PS';

  @override
  String get statAttack => 'Ataque';

  @override
  String get statDefense => 'Defensa';

  @override
  String get statSpecialAttack => 'Ataque especial';

  @override
  String get statSpecialDefense => 'Defensa especial';

  @override
  String get statSpeed => 'Velocidad';

  @override
  String statBarLabel(String stat, int value, int maximum) {
    return '$stat, $value de $maximum';
  }

  @override
  String radarAxisLabel(String stat, int value) {
    return '$stat, $value';
  }

  @override
  String radarAxisOverLabel(String stat, int value) {
    return '$stat, $value, supera la escala';
  }

  @override
  String get statsTotal => 'Total';

  @override
  String statsTotalLabel(int total) {
    return 'Total, $total';
  }

  @override
  String get radarInfo => 'Cómo leer el radar';

  @override
  String get radarScaleTitle => 'Escala del radar';

  @override
  String get radarInnerRing => 'línea interior';

  @override
  String get radarMiddleRing => 'línea media';

  @override
  String get radarOuterRing => 'borde';

  @override
  String radarOverScale(int ring) {
    return 'supera $ring';
  }

  @override
  String artworkLabel(String name) {
    return 'Ilustración oficial de $name';
  }

  @override
  String get detailFailureTitle => 'No pudimos cargar este Pokémon';

  @override
  String get detailOfflineTitle => 'Sin conexión';

  @override
  String detailOfflineBody(String name) {
    return '$name todavía no está guardado en este dispositivo. Los que ya abriste llevan una marca en la lista.';
  }

  @override
  String get detailOfflineBodyUnknown =>
      'Este Pokémon todavía no está guardado en este dispositivo. Los que ya abriste llevan una marca en la lista.';

  @override
  String detailOfflineBodyTemporary(String name) {
    return '$name no se abrió en esta sesión, y este dispositivo no puede guardar datos ahora.';
  }

  @override
  String get detailOfflineBodyTemporaryUnknown =>
      'Este Pokémon no se abrió en esta sesión, y este dispositivo no puede guardar datos ahora.';

  @override
  String get notFoundTitle => 'Ese Pokémon no existe';

  @override
  String get notFoundBody =>
      'No hay ninguna entrada con ese número en el índice.';

  @override
  String get typeNormal => 'Normal';

  @override
  String get typeFire => 'Fuego';

  @override
  String get typeWater => 'Agua';

  @override
  String get typeElectric => 'Eléctrico';

  @override
  String get typeGrass => 'Planta';

  @override
  String get typeIce => 'Hielo';

  @override
  String get typeFighting => 'Lucha';

  @override
  String get typePoison => 'Veneno';

  @override
  String get typeGround => 'Tierra';

  @override
  String get typeFlying => 'Volador';

  @override
  String get typePsychic => 'Psíquico';

  @override
  String get typeBug => 'Bicho';

  @override
  String get typeRock => 'Roca';

  @override
  String get typeGhost => 'Fantasma';

  @override
  String get typeDragon => 'Dragón';

  @override
  String get typeDark => 'Siniestro';

  @override
  String get typeSteel => 'Acero';

  @override
  String get typeFairy => 'Hada';
}
