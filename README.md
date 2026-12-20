# Pokédex

App de Flutter para Android, iOS y Web que lista los Pokémon de [PokéAPI](https://pokeapi.co/) por páginas, abre el detalle de cada uno y sigue funcionando sin conexión con lo que ya guardó. Desde 840 px de ancho muestra listado y detalle lado a lado, y en Web cada detalle tiene su propia URL. Es la entrega de una prueba técnica: el alcance de producto es pequeño a propósito y la ingeniería es la de un proyecto grande.

- **Demo web:** <https://pokedex-87220.web.app>. Se publica sola con cada cambio de `main`.
- **Video sin conexión:** [47 segundos sobre el sitio publicado](docs/media/pokedex-offline.mp4). Con red se abren Bulbasaur y Charmander; Charizard ya estaba guardado de antes. Sin red, una recarga completa abre la app desde su service worker con el listado y los tres guardados. Al abrir Squirtle, que nunca se abrió, la petición falla, sale el aviso de sin conexión y Squirtle muestra su estado sin conexión. La red se cortó con las herramientas de Chrome, que no cambian lo que el navegador reporta como conexión: por eso el aviso llega con el primer fallo y no al recargar (AC-O1).
- **APK de Android:** en la [versión v1.0.0](https://github.com/JorgeDiazz/pokedex/releases/tag/v1.0.0), que CI arma al crear la etiqueta.

[![La app sin conexión: el aviso arriba, el listado con los Pokémon guardados y el detalle de Charizard leído de la base local](docs/media/pokedex-offline.jpg)](docs/media/pokedex-offline.mp4)

## Cómo correr

Hace falta Flutter 3.50.3, la versión fijada en [`.fvmrc`](.fvmrc). Con [FVM](https://fvm.app), `fvm use` la instala y los comandos llevan `fvm` delante. Para iOS, un Mac con Xcode; para Android, el SDK de Android.

```sh
flutter pub get
flutter devices         # lista los equipos conectados, los emuladores abiertos y Chrome
flutter run             # Android o iOS, en el emulador, simulador o equipo conectado
flutter run -d <id>     # uno concreto, con el id que da flutter devices
flutter run -d chrome   # Web
```

No hay banderas, variables de entorno ni pasos de generación de código: lo generado está versionado (AC-R1).

Para la build de Web que se publica, con el motor gráfico dentro y el service worker que la abre sin conexión ([0004](docs/decisions/0004-offline-on-web.md)):

```sh
flutter build web --release --wasm --no-web-resources-cdn --web-content-hash
dart run tool/service_worker.dart build/web
firebase emulators:start --only hosting --project demo-pokedex   # la sirve con las cabeceras de firebase.json, sin tocar la nube
```

## Cómo verificar

```sh
tool/check.sh                         # todo lo que corre CI
tool/check.sh --quick                 # solo formato y análisis
tool/check.sh --no-goldens            # todo menos los golden, como CI en Linux
tool/check.sh --goldens               # solo los golden, en macOS
tool/check.sh --update-goldens        # vuelve a escribir las imágenes golden, en macOS
tool/check.sh --e2e                   # el flujo de punta a punta en Chrome, con chromedriver
tool/check.sh --e2e <id> [--profile]  # el mismo flujo en un simulador o un emulador
tool/mutation.sh                      # mutation testing del dominio, los datos y los Cubits
```

Es un solo comando para personas, agentes y CI (G-P1): formato, análisis, `bloc lint`, código generado al día, archivos de configuración, tests en orden aleatorio, tests en Chrome, cobertura mínima, trazabilidad, mensajes de commit y nombre de la rama. Con FVM: `fvm exec tool/check.sh`.

Además de Flutter necesita:

- **Chrome**, donde corren los tests del código que solo compila para Web. Si no está en su sitio de siempre, `CHROME_EXECUTABLE` con la ruta.
- **Node.js**, que comprueba la sintaxis del JavaScript de Web.
- **`jq`**, que leen los hooks de los agentes y sus tests.

Los golden tests se comparan solo en macOS. En Linux y Windows corre todo lo demás, que es lo que hace CI ([0007](docs/decisions/0007-toolchain-and-testing.md)).

El flujo de punta a punta abre el listado, pagina, abre un detalle, vuelve, se queda sin red y la recupera, contra una API falsa ([0007](docs/decisions/0007-toolchain-and-testing.md)). CI lo corre en Chrome y en un emulador de Android en cada pull request que puede cambiar la app, y en un simulador de iOS tras cada cambio de `main`. Mutation testing corre antes de cada versión: en la última corrida, los tests detectaron el 100 % de los mutantes del dominio y de los datos, y el 96,1 % de los de los Cubits.

## Las nueve preguntas

### P-1. Arquitectura y escalabilidad

Clean ligera sobre un workspace de Dart: dominio, datos y sistema de diseño son paquetes, y la presentación vive en `lib/`, por feature. La decisión, con las opciones descartadas, está en [0001](docs/decisions/0001-architecture.md).

| Dónde | Qué tiene | Qué puede importar |
|---|---|---|
| [`packages/pokedex_domain`](packages/pokedex_domain/lib/src/) | Entidades, cinco fallos tipados y los contratos: `PokemonRepository`, `ConnectionMonitor`, `ErrorReporter` | Solo `equatable` y `meta` |
| [`packages/pokedex_data`](packages/pokedex_data/lib/src/) | Cliente de PokéAPI, base de datos `drift` y `CachedPokemonRepository` | El dominio. Nada de Flutter |
| [`packages/app_ui`](packages/app_ui/lib/src/) | Tokens, tema claro y oscuro, componentes | Flutter y `material_ui`. No conoce el dominio |
| [`lib/app/`](lib/app/) | Arranque, rutas y [`dependencies.dart`](lib/app/dependencies.dart), el único lugar que arma los datos y los plugins | Todo |
| `lib/pokedex/`, `lib/pokemon_detail/`, `lib/connection/` | El Cubit y las pantallas de cada feature | Dominio y `app_ui`. No se importan entre sí |

Por qué sirve para crecer:

- **Las capas las impone el paquete, y lo que el compilador no ve lo impone un test.** [`test/architecture/architecture_test.dart`](test/architecture/architecture_test.dart) comprueba las reglas G-A1 a G-A8: por ejemplo, que ningún Cubit importe Flutter y que ninguna pantalla importe el paquete de datos. Quien las rompa ve CI en rojo.
- **Cada crecimiento tiene su camino escrito.** Una lógica repetida en dos Cubits crea casos de uso en el dominio. Una segunda app que comparta features pasa a un paquete por feature, moviendo carpetas, porque las features ya no se importan entre sí. Un segundo entorno es otro punto de entrada que le pase a `bootstrap` sus dependencias ([`bootstrap.dart`](lib/app/bootstrap.dart)). Datos en tiempo real serían otro origen que escribe en la misma base, sin tocar los Cubits ([0005](docs/decisions/0005-state-with-cubit.md)).
- **Web es la misma app.** El código de cada plataforma vive solo en [`lib/app/platform/`](lib/app/platform/), elegido con un import condicional, y [`tool/web_imports.dart`](tool/web_imports.dart) falla si algo nativo (`dart:io`, `dart:ffi`, el SQLite nativo) llega a la build de Web (G-A8). La base de datos es la misma en las tres plataformas; en Web, SQLite en WebAssembly ([0003](docs/decisions/0003-cache-policy.md)).
- **Lo que no se añadió tiene su condición escrita**: casos de uso que solo reenviarían la llamada, un paquete por feature, sabores y un contenedor de inyección (0001, "Qué no se añade").

### P-2. Trade-offs

El enunciado pide como máximo un día de desarrollo efectivo (T-1). No lo cumplí, y fue una decisión: el 17 de diciembre descarté un presupuesto de ocho horas con lista de recortes, repartí el trabajo del jueves 17 al domingo 20 y fijé que el tiempo no es motivo para quitar un criterio (G-P8, [bitácora](docs/journal.md), fila 10).

**Cómo se repartió**, según la bitácora y las fechas de los commits:

- Jueves 17: especificación, diseño y andamiaje.
- Viernes 18: entrega continua, harness de IA, dominio, datos, Cubits, sistema de diseño y pantallas.
- Sábado 19: plataforma, datos del diseño, Web sin conexión, navegación, golden de pantallas, y punta a punta y calidad.
- Del sábado 19 por la noche al domingo 20: la entrega, con el video, la verificación manual, este README y la versión v1.0.0.

Cada bloque anota su tiempo efectivo en la columna "Real" del [plan](specs/03-plan.md), separado en construcción y correcciones tras las revisiones. Varios bloques se construyeron en paralelo, cada uno con su agente ([ai/notes.md](ai/notes.md)): la suma mide trabajo, no horas de reloj. Los bloques 1 a 16 suman 32 h 55 min, más de tres veces el día del enunciado. Los bloques 0 (especificación, diseño y entorno) y 4 (pruebas desechables) no tienen tiempo anotado: se hicieron el jueves 17, antes de que el plan anotara cada bloque.

**Por qué.** El presupuesto de un día dejaba fuera la recarga sin conexión en Web, el reintento automático al volver la red, las vistas previas de cada estado, mutation testing y el video (bitácora, fila 16). Y lo caro de introducir tarde, como el motor de almacenamiento, la generación de código o los tokens de diseño, se adoptó desde el inicio, porque migrar después cuesta más (0001).

**Qué se sacrificó.** El timebox, no el alcance. El alcance de producto se mantuvo pequeño por decisión propia, no por tiempo (A#19): lo que quedó fuera está en "[Fuera de alcance](specs/01-acceptance.md#fuera-de-alcance)", cada punto con su razón, y pasa a P-9.

**Lo que costó:**

- Más tiempo que el pedido, en la medida que diga la cifra de arriba.
- En la mayoría de los bloques, corregir lo que encontraron las revisiones tomó más que construir. En los Cubits, 31 minutos de construcción y 59 de correcciones; en las pantallas, 1 h 32 min y 2 h. Es el precio de que un agente que no escribió el bloque intente romperlo antes de integrarlo.
- Más piezas que mantener: un paso de generación de código, dos archivos de `drift` y cabeceras de aislamiento en Web, y un service worker propio (0003 y 0004, "Qué sacrificamos").

### P-3. Estado y efectos

El flujo de "UI, estado, datos" ([0005](docs/decisions/0005-state-with-cubit.md)):

1. La pantalla llama un método del Cubit, por ejemplo `PokedexCubit.loadNextPage()`.
2. El Cubit le pide al repositorio que sincronice: `ensurePage(n)`, que devuelve `Future<void>`.
3. El repositorio pide a PokéAPI, si el dato falta o venció, y escribe en la base local.
4. La base emite por `watchPokedex()`, el Cubit emite un estado nuevo y la pantalla se reconstruye.

La base local es la única fuente de lo que se pinta (G-D7): una respuesta de red nunca llega directo a una pantalla. El contrato y su política están documentados en [`pokemon_repository.dart`](packages/pokedex_domain/lib/src/pokemon_repository.dart).

Cómo se evita el acoplamiento:

- Los Cubits conocen el dominio e importan `package:bloc`; nunca Flutter, `flutter_bloc`, HTTP ni la base (G-A4, G-A5). Se prueban con dobles del contrato, sin widgets.
- Las pantallas leen sus Cubits del árbol y no crean repositorios. Las features no se conocen: avisan una selección con una función y `lib/app/` navega (G-A7).
- `app_ui` no conoce el dominio: recibe los textos por parámetro y las imágenes como un proveedor que `lib/app/` arma sobre el repositorio ([0004](docs/decisions/0004-offline-on-web.md)).
- Los errores cruzan las capas como cinco fallos tipados, sin texto, y cada pantalla elige su mensaje (P-6).
- La única excepción al estado en Cubits es qué Pokémon está seleccionado: vive en la URL, para que recargar y los enlaces directos funcionen sin duplicarlo (AC-S1, [0006](docs/decisions/0006-navigation-and-layout.md)).

La forma del estado sigue al comportamiento. [`PokedexState`](lib/pokedex/cubit/pokedex_state.dart) es una sola clase, porque los ítems cargados sobreviven al fallo de una página posterior (AC-L10). [`PokemonDetailState`](lib/pokemon_detail/cubit/pokemon_detail_state.dart) son cinco clases selladas que se excluyen. Hay un Cubit de detalle por id abierto, y al cerrarse cancela su petición en curso (AC-N1).

### P-4. Offline y caché

La política completa está en [0003](docs/decisions/0003-cache-policy.md); las tablas, en [`tables.dart`](packages/pokedex_data/lib/src/tables.dart), y la implementación, en [`cached_pokemon_repository.dart`](packages/pokedex_data/lib/src/cached_pokemon_repository.dart).

**Qué se guarda**, en SQLite con `drift`, en las tres plataformas, y solo lo que el usuario vio (A#3):

- Las páginas del listado: posición, id y nombre de cada entrada, fecha de guardado y si hay página siguiente, además del total que reporta la API.
- Los detalles, con solo los campos que se muestran, en columnas tipadas. La respuesta de la API pesa hasta 500 KB; la fila guardada, menos de 8 KB (AC-O9).
- Las imágenes, en bytes, con un tope de 50 MB: al pasarlo se borran las que llevan más tiempo sin usarse (AC-O12). También se recuerda por 24 horas qué imagen no existe, para no volver a pedirla (AC-L13).

**Cómo se versiona.** El esquema tiene versión, hoy la 2 (`schemaVersion` en [`database.dart`](packages/pokedex_data/lib/src/database.dart)). Cada versión queda exportada en [`drift_schemas/`](packages/pokedex_data/drift_schemas/pokedex/) y un test falla si el código no coincide con el último esquema exportado (G-D4). La migración de la 1 a la 2 conserva lo guardado, corre en una sola transacción y se puede repetir si se corta: lo prueba [`migration_from_v1_test.dart`](packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart). Una versión desconocida recrea las tablas: lo guardado es una copia de la API, así que se puede perder la caché, nunca el arranque (AC-O7).

**Cómo se invalida.** Por edad, con las 24 horas de vigencia que la propia API declara (`cache-control: max-age=86400`):

| Lo guardado | Qué pasa |
|---|---|
| Vigente, menos de 24 h | Se muestra, sin ninguna petición (AC-O5) |
| Vencido | Se muestra de inmediato y se revalida por detrás. Si responde, reemplaza lo guardado; si falla, queda lo guardado (AC-O6) |
| Ausente | Se pide y se espera. Si falla, la pantalla muestra el fallo tipado |

En el listado esto va página por página, y revalidar una no bloquea pedir la siguiente. Actualizar, con el botón o deslizando hacia abajo en móvil, vuelve a pedir la primera página y marca vencidas las demás (AC-L14). Las imágenes no vencen, porque su URL identifica su contenido: solo salen por el tope. No se revalida con ETag: la API responde 304, pero no expone esa cabecera al navegador.

**Conflicto entre guardado y remoto.** La API es de solo lectura, así que no hay nada que fusionar: lo remoto gana y reemplaza las filas de esa página o de ese detalle en una transacción. Si la petición falla, lo guardado se queda.

**En Web** la base vive en el sistema de archivos privado del navegador, que pide las cabeceras de aislamiento de [`firebase.json`](firebase.json). Las peticiones salen con `fetch_client` en modo `no-store` ([`platform_web.dart`](lib/app/platform/platform_web.dart)): con el cliente por defecto, la caché HTTP del navegador respondía un "actualizar" sin tocar la red. La base local es la única caché.

**Saber que no hay red.** El aviso de "sin conexión" sale de dos señales: lo que reporta el sistema y el resultado de cada petición, que dice cuándo empezó, para que un fallo viejo no deje el aviso pegado. Lo que reporta el sistema nunca impide intentar una petición (AC-N4). Al volver la red, cada pantalla vuelve a asegurar lo que muestra (AC-O10).

### P-5. Flutter Web

Las decisiones están en [0004](docs/decisions/0004-offline-on-web.md) y [0006](docs/decisions/0006-navigation-and-layout.md).

- **Responsive.** Un solo corte, en 840 px, escrito en [`app_breakpoints.dart`](packages/app_ui/lib/src/tokens/app_breakpoints.dart) y en ningún otro lugar (G-U3). Por debajo, el listado ocupa la pantalla y el detalle se abre encima. Desde ahí, listado a la izquierda y detalle a la derecha, con una portada que muestra los atajos de teclado mientras no hay selección. Girar o cambiar el ancho conserva lo cargado, la selección y el primer ítem visible (AC-R4).
- **Navegación.** `go_router` con rutas tipadas: `/` y `/pokemon/:id` son rutas hermanas que construyen la misma página con la misma clave ([`routes.dart`](lib/app/routes.dart)), así que pasar de una a otra no pierde el estado. La URL es la selección: recargar y abrir un enlace directo funcionan, atrás y adelante recorren los Pokémon visitados y las URLs van sin `#`. Hosting responde con `index.html` a toda ruta sin extensión.
- **Escritorio.** Tab y Enter recorren el listado y abren un detalle, Esc devuelve el foco al listado y el foco siempre se ve. Las filas responden al puntero, el cursor cambia sobre lo que se puede pulsar, la barra de desplazamiento es visible y el título de la pestaña sigue a la pantalla (AC-R5 a AC-R7, [`pokedex_page.dart`](lib/app/view/pokedex_page.dart)). Actualizar es un botón en todas las plataformas, no solo un gesto.
- **Performance.** La build lleva `--wasm` y el motor gráfico dentro (`--no-web-resources-cdn`), con huella en los nombres de archivo: Hosting guarda un año los archivos con huella y revalida los demás. Las dos tipografías van empaquetadas y recortadas, 141.584 bytes en lugar de 2.598.664 ([`fonts/README.md`](packages/app_ui/assets/fonts/README.md)). Las filas no usan desenfoque ni opacidad animada (G-U6). En Chrome, la medida del movimiento (AC-M6) da un percentil 90 de entre 1,2 y 2,2 ms al construir y al pintar cada cuadro, lejos de los 8 ms del presupuesto. De las siete corridas hechas tras el último cambio del test, tres, todas con el equipo cargado, perdieron un cuadro suelto: medirlo con el equipo libre y con una traza está en los pendientes ([0010](docs/decisions/0010-motion.md)).
- **Sin conexión.** Las imágenes se guardan en la base propia, porque GitHub sirve los sprites con 5 minutos de caché y `cached_network_image` no guarda nada en Web. Un service worker propio, [`tool/service_worker.js`](tool/service_worker.js), guarda el arranque de la app, así que recargar la pestaña sin red la vuelve a abrir con sus datos (AC-O11). Flutter 3.50.3 ya no genera uno que lo haga.

Limitaciones, encontradas o previstas:

| Limitación | Cómo se mitiga |
|---|---|
| Las cabeceras de aislamiento que pide la base impiden abrir ventanas emergentes de otros orígenes, como un inicio de sesión de terceros | Hoy no hay inicio de sesión. Si llega uno con ventana emergente, se quitan las cabeceras y la base usa IndexedDB (0003) |
| El navegador no dice por qué falló una petición sin respuesta | Se clasifica como sin conexión en todas las plataformas, con su mensaje propio (AC-N2) |
| Algunos navegadores embebidos no dejan que el worker de la base haga peticiones, y la base no abre | A los 30 segundos la app sigue sobre una base en memoria, lo reporta y muestra un aviso fijo de que no se guardará nada ([`dependencies.dart`](lib/app/dependencies.dart)) |
| Un despliegue nuevo solo se ve cuando ninguna pestaña usa el anterior | Es a propósito: una página nunca mezcla archivos de dos builds (0004) |
| Chrome no mide cobertura del código de la app que solo compila para Web | Cada archivo `*_web.dart` tiene un test que corre en Chrome y lo importa, y `tool/check.sh` falla sin él o sin Chrome (AC-E11) |
| La prueba automática de Web corre solo en Chrome | Safari y Firefox no se comprobaron en esta entrega: están en los pendientes (A#12) |

### P-6. Calidad

Tres decisiones de código limpio, cada una con dónde verla:

1. **Los fallos son tipos, no texto.** [`pokedex_failure.dart`](packages/pokedex_domain/lib/src/pokedex_failure.dart) define `PokedexFailure` como una clase sellada de cinco casos, sin mensaje. La capa de datos clasifica cada petición fallida en uno, y la interfaz elige el texto con un `switch` sin caso por defecto: `reason` en [`lib/l10n/formatting.dart`](lib/l10n/formatting.dart). Un sexto caso no compila hasta que cada `switch` decide qué hacer con él. El estado del detalle sigue la misma idea: cinco clases selladas en [`pokemon_detail_state.dart`](lib/pokemon_detail/cubit/pokemon_detail_state.dart) y un `switch` en `_stateLayout` de [`pokemon_detail_view.dart`](lib/pokemon_detail/view/pokemon_detail_view.dart).
2. **Sincronizar no devuelve datos.** En [`PokemonRepository`](packages/pokedex_domain/lib/src/pokemon_repository.dart), `ensurePage` y `ensurePokemon` devuelven `Future<void>`, y lo que se muestra llega solo por `watchPokedex` y `watchPokemon`. Hay un solo camino hasta la pantalla, y el Cubit del listado lleva una sola cuenta, cuántas páginas pidió: lo demás lo lee del último listado con las reglas de [`PokedexListing`](packages/pokedex_domain/lib/src/pokedex_listing.dart). Las reglas de [`PokedexCubit`](lib/pokedex/cubit/pokedex_cubit.dart) caben en el comentario de su clase.
3. **Ningún valor visual se escribe a mano.** Colores, tamaños de texto, espaciados, radios, duraciones y curvas salen de [`packages/app_ui/lib/src/tokens/`](packages/app_ui/lib/src/tokens/). No depende de la disciplina: [`literals_test.dart`](packages/app_ui/test/architecture/literals_test.dart) rechaza `Duration(`, `Curves.`, `Color(` y medidas escritas fuera de esa carpeta, y el test de arquitectura hace lo mismo con las pantallas de la app (G-U4, G-U7).

Las tres siguen el mismo principio que el resto del proyecto: una regla que importa tiene una comprobación que falla, y [02-guardrails.md](specs/02-guardrails.md) dice cuál es la de cada una.

### P-7. Testing

Qué se probó, por nivel ([0007](docs/decisions/0007-toolchain-and-testing.md), "Niveles de prueba"):

| Nivel | Dónde | Qué asegura |
|---|---|---|
| Dominio y datos | [`packages/pokedex_domain/test/`](packages/pokedex_domain/test/), [`packages/pokedex_data/test/`](packages/pokedex_data/test/) | El id desde la URL, la vigencia con un reloj falso, la revalidación, el tope de imágenes, el 404, la cancelación y la migración. Con un cliente de la API falso, escrito a mano, y SQLite real en memoria: las consultas se prueban de verdad |
| Cubits | [`test/pokedex/cubit/`](test/pokedex/cubit/), [`test/pokemon_detail/cubit/`](test/pokemon_detail/cubit/), [`test/connection/cubit/`](test/connection/cubit/) | La secuencia completa de estados de cada caso: carga, una sola petición por página (AC-L9), fallo de página que conserva los ítems, regreso de la red. Con `bloc_test` |
| Pantallas y accesibilidad | [`test/pokedex/view/`](test/pokedex/view/), [`test/pokemon_detail/view/`](test/pokemon_detail/view/), [`test/app/view/`](test/app/view/) | Cada estado, en español y en inglés. En los `*_guidelines_test.dart`, áreas de 48 px medidas en lo que se dibuja, contraste y texto al 200 %, en los dos temas, en vertical y apaisado |
| Golden | [`test/pokedex/view/goldens/ci/`](test/pokedex/view/goldens/ci/), [`test/pokemon_detail/view/goldens/ci/`](test/pokemon_detail/view/goldens/ci/), [`test/app/view/goldens/ci/`](test/app/view/goldens/ci/), [`packages/app_ui/test/src/previews/goldens/ci/`](packages/app_ui/test/src/previews/goldens/ci/) | Cada pantalla y cada estado en teléfono vertical, apaisado y ventana ancha, y cada componente, en claro y oscuro. Se comparan solo en macOS |
| Arquitectura | [`architecture_test.dart`](test/architecture/architecture_test.dart), [`literals_test.dart`](packages/app_ui/test/architecture/literals_test.dart) | Las reglas de capas y de tokens |
| Código solo para Web | [`test/platform/platform_web_test.dart`](test/platform/platform_web_test.dart), [`test/web/`](test/web/) | En Chrome: el cliente de Web nunca usa la caché del navegador, y el service worker guarda y responde lo que debe |
| Scripts | [`test/tool/`](test/tool/) | Que cada verificación falle cuando debe: commits, cobertura, trazabilidad, hosting, configuración |
| Punta a punta | [`integration_test/`](integration_test/), con su [corrida en CI](https://github.com/JorgeDiazz/pokedex/actions/runs/50568221014) | Abrir, paginar, abrir un detalle, volver, quedar sin conexión y seguir viendo lo guardado, contra una API falsa, en Chrome, iOS y Android (AC-E10) |
| Manual | [`docs/manual-checklist.md`](docs/manual-checklist.md) | Lo que depende de GitHub, de un dispositivo o de leer un documento: el APK de la versión, las skills, este README y las notas de IA. Lo pospuesto, como la medida del movimiento en un Android físico, está en los pendientes |

Por qué así:

- **El riesgo está en la caché y en las transiciones de red**, y ahí se concentra la exigencia: CI pide 100 % de cobertura en dominio y datos, 90 % en la app y `app_ui`, y ningún archivo por debajo de 80 % ([`tool/coverage_gate.dart`](tool/coverage_gate.dart), AC-E11). Hoy: 100 % en dominio (61 líneas) y datos (329), 97,9 % en la app (1.682) y entre 98,1 % y 98,3 % en `app_ui` (2.691), según la corrida.
- **Un test que no puede fallar no cuenta.** Cada bloque lo revisó un agente que no lo escribió, sembrando errores para ver qué tests los detectaban. Los Cubits pasaron tres revisiones con más de 150 mutaciones sembradas (bitácora, fila 111). Después, mutation testing lo midió ([`tool/mutation.sh`](tool/mutation.sh), AC-E8): los tests detectan el 100 % de los mutantes del dominio y de los datos, y el 96,1 % de los de los Cubits (122 de 127). Cada paquete tiene su mínimo, 99 % en dominio y datos y 96 % en los Cubits, y quedar por debajo hace fallar la corrida ([0007](docs/decisions/0007-toolchain-and-testing.md)).
- **Cada test nombra el criterio que ejercita**, y [`tool/traceability.dart`](tool/traceability.dart) cruza criterios y tests en la [matriz de trazabilidad](docs/traceability.md) (AC-H5).
- Ningún test toca la red ni se salta, y corren en orden aleatorio (G-T1, G-T9).

En total, `tool/check.sh` corre 2.047 tests: 1.017 de la app, 685 de `app_ui`, 243 de datos y 48 de dominio en la máquina virtual de Dart, 25 en Chrome y 29 golden. Aparte están los dos de `integration_test/`: el flujo de punta a punta y la medida del movimiento.

### P-8. Git

- **Una rama y un pull request por bloque** del [plan](specs/03-plan.md), con nombre `tipo/descripcion_corta` (G-P10). Nadie sube a `main`: todo entra por pull request con CI en verde (G-P7).
- **Se integra sin aplastar**, con un commit de integración que lleva el título del pull request y su número (G-P11), como `8d0308b feat(design_data): show both types of a row and the hidden ability (#19)`. `git log --first-parent main` se lee como un bloque por línea, y el historial completo conserva cada ciclo de test. Una excepción: el #25 entró aplastado por error, y el #26, que no cambia ningún archivo, devolvió sus commits a la historia (bitácora, fila 158).
- **Mensajes.** Título según Conventional Commits, en inglés, en imperativo y minúsculas, de 72 caracteres como máximo. El cuerpo es solo una lista con `* `: cada línea empieza por un verbo en pasado, como `Added`, `Fixed` o `Changed`, y lleva los criterios entre paréntesis. Sin líneas de coautoría (G-P4).
- **El test primero, en su propio commit.** En dominio, datos, Cubits y scripts, un commit `test:` trae solo el test y queda en rojo; el `feat:` o `fix:` siguiente lo pone en verde (G-T4). Solo la punta de la rama pasa `tool/check.sh` entero.
- **Pin.** Un test que fija un comportamiento que ya existe, por ejemplo para que una mutación deje de sobrevivir, va en un commit `test:` cuyo título empieza por `pin` y que llega en verde: `b0b4755 test(data): pin the data of the version 1 up to the last schema`. Solo vale si sus tests fallan al romper lo que fija.
- **Se comprueba.** [`tool/commit_messages.dart`](tool/commit_messages.dart) y [`tool/branch_name.dart`](tool/branch_name.dart) corren dentro de `tool/check.sh`, en local y en CI. Las reglas completas están en las [convenciones](docs/conventions.md#commits).

Un par real del pull request #19, en el orden en que entró:

```
caaa243 test(data): expect a version 1 that already has the new column to open

* Added a test that a database still marked as the version 1 but with the column of the version 2 opens as the version 2 with its data, which today fails with a duplicate column (AC-O7)
```

```
24e4be7 fix(data): add the column of the version 2 only when it is missing

* Fixed the step from the version 1, which failed with a duplicate column on a database that already had it and stayed unusable: it now checks the column before adding it, so it can run twice (AC-O7)
```

Dos excepciones, anotadas en la bitácora: los mensajes de los primeros commits se reescribieron al estándar el primer día, cuando nadie más había clonado el repositorio (fila 70), y los commits del andamiaje traen test y código juntos, porque la regla del `test:` aparte llegó el segundo día y lo ya integrado no se reescribió (fila 74).

### P-9. Pendientes

Lo que quedó fuera está en "[Fuera de alcance](specs/01-acceptance.md#fuera-de-alcance)", cada punto con una razón técnica o de producto. En orden de prioridad para un producto real:

1. **Reporte de errores en producción.** Hoy todo error no controlado de Flutter, de la plataforma y de los Cubits llega a un único punto, [`ErrorReporter`](packages/pokedex_domain/lib/src/error_reporter.dart), que escribe en la consola (AC-N5). Conectar Sentry o Crashlytics es escribir otra implementación en `lib/app/` y pasarla a `bootstrap` en lugar de `ConsoleErrorReporter`, sin tocar pantallas ni Cubits. Va primero porque hoy un error en el equipo de un usuario no lo ve nadie.
2. **Safari y Firefox.** La app web se comprobó en Chrome, el navegador que nombra el enunciado (A#12). En iPhone todos los navegadores usan el motor de Safari, y los dos cargan otras variantes del motor de Flutter y guardan los datos de otra forma, así que para un producto real es lo siguiente: recorrer en cada uno la [lista sin conexión](docs/manual-checklist.md) (primera visita, recarga sin red, la base en su worker, varias pestañas) y llevar la prueba de punta a punta a Safari con `safaridriver`, que `flutter drive` soporta de forma experimental. Quedó fuera por decisión de Jorge.
3. **Búsqueda por nombre, también sin conexión.** Los nombres salen del mismo endpoint del listado: una petición con `limit` igual al total que ya se guarda, escrita en la tabla de entradas. Buscar es una consulta de `drift`, expuesta como otro stream del contrato, y esa pantalla pasa a Bloc con transformadores, para esperar entre teclas y cancelar la búsqueda anterior (0005, "Qué nos haría cambiar"). Filtrar por tipo necesita el tipo de cada Pokémon, que solo da el detalle o un endpoint que el enunciado no fija: es una decisión de producto antes que técnica.
4. **Publicación en tiendas.** Hoy [`release.yml`](.github/workflows/release.yml) compila para cada etiqueta un APK firmado con la llave de depuración, que sirve para probar y no para una tienda. Faltan una firma propia, con la llave y los certificados como secretos de CI, y que ese flujo suba a la pista interna de Google Play y a TestFlight.
5. **Nombres de habilidades traducidos.** Piden `GET /ability/{nombre}`, una petición por habilidad, fuera de los dos endpoints del enunciado. Se pedirían al guardar un detalle y se guardarían con él, en una versión 3 del esquema con su migración, siguiendo la skill [`change-db-schema`](.claude/skills/change-db-schema/).
6. **El presupuesto de cuadros, medido donde importa (AC-M6).** En Chrome, el percentil 90 queda muy por debajo de los 8 ms, pero tres de las siete corridas hechas tras el último cambio del test, todas con el equipo cargado, perdieron un cuadro suelto. Falta medirlo con el equipo libre y con una traza, y en un Android físico de gama baja ([0010](docs/decisions/0010-motion.md)). Si la traza muestra que la causa es la app, se arregla con su test; si es el navegador, se revisa el criterio.
7. **La revisión automática, comentando (AC-H8).** El trabajo `Agent review` corre en cada pull request y, sin su secreto, se omite con un aviso y no bloquea; eso está comprobado. Falta guardar el secreto en GitHub y verlo comentar. Quedó fuera por decisión de Jorge.
8. **La identidad del despliegue, probada desde `main` (AC-E12).** Desde una rama, un flujo que pide un token de Google ya es rechazado, y los dos flujos que despliegan funcionan. Falta probar que también se rechaza un flujo de `main` que no sea de esos dos: un pull request con ese flujo de prueba, que se integra, se corre una vez y se quita. Quedó para después por decisión de Jorge.

## Cómo se construyó con agentes de IA

Los agentes escribieron la mayor parte del código y de los documentos, dentro de un harness que es parte del entregable ([0008](docs/decisions/0008-ai-harness.md)):

- **Guías**, antes de escribir: [`AGENTS.md`](AGENTS.md) dice por dónde empezar, la [especificación](specs/) da un ID a cada requisito y a cada regla, y [`.claude/skills/`](.claude/skills/) guarda los pasos de las tareas que se repiten.
- **Sensores**, después: `tool/check.sh` es la misma verificación para agentes, personas y CI. Los hooks de [`.claude/`](.claude/) formatean, impiden editar código generado y corren la verificación rápida al cerrar cada turno. El agente [`reviewer`](.claude/agents/reviewer.md) revisa cada bloque sin haberlo escrito y siembra violaciones en una copia para ver si las comprobaciones fallan.
- **Registro**: [`ai/notes.md`](ai/notes.md) cuenta, bloque por bloque, qué delegué, qué decidí yo y qué les corregí. No se publican transcripciones.

## Documentación

- Especificación: [enunciado](specs/00-brief.md), [criterios de aceptación](specs/01-acceptance.md), [reglas](specs/02-guardrails.md) y [plan](specs/03-plan.md).
- [Decisiones](docs/decisions/): arquitectura, imagen del listado, caché, Web sin conexión, estado, navegación, herramientas y pruebas, harness de IA, diseño visual y movimiento.
- [Bitácora](docs/journal.md): cómo se llegó a cada decisión, con los cambios de rumbo y quién decidió.
- [Supuestos](docs/assumptions.md), [convenciones](docs/conventions.md), [matriz de trazabilidad](docs/traceability.md) y [lista de verificación manual](docs/manual-checklist.md).
- [Diseño](design/README.md): el prototipo aprobado, sus tokens y dónde la app se aparta de él.

Proyecto de evaluación, sin relación con Nintendo, Game Freak ni The Pokémon Company.
