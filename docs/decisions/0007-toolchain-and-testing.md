# 0007. Herramientas, pruebas y entrega

## Contexto

La prueba pregunta qué se probó y por qué (P-7), por decisiones de código limpio (P-6) y por la estructura de commits (P-8). El proyecto se construye en gran parte con agentes de IA, así que necesita comprobaciones automáticas que no dependan de que alguien lea cada línea. Se eligen las herramientas de un proyecto grande ([0001](0001-architecture.md)).

Versiones verificadas en pub.dev el 17 de diciembre de 2026.

## Decisión: herramientas

| Tema | Elección | Razón |
|---|---|---|
| Flutter | 3.50.3 (Dart 3.14.3), fijado con FVM para el proyecto y en CI. Es también la versión global del equipo de desarrollo | Es la versión estable actual. `bloc_lint` exige Dart 3.14 |
| Paquetes | Workspace de Dart | Un solo `flutter pub get` y un solo archivo de versiones |
| Generación de código | `build_runner` 2.17 con tres generadores: `json_serializable` para los modelos de la API, el de `drift` para la base de datos y `go_router_builder` para las rutas | Cada campo, tabla y ruta se declara una sola vez. Lo generado se versiona y `tool/check.sh` falla si está desactualizado (G-P3) |
| Traducciones | Las integradas de Flutter (`gen-l10n`) | Estándar, sin dependencias |
| Lints | `very_good_analysis` 11 y `bloc_lint` | Reglas estrictas y convenciones de bloc comprobadas por máquina |
| HTTP | `http` 1.7 | Cliente oficial, intercambiable y con cancelación de peticiones. Un solo cliente propio lo envuelve |
| Verificación | `tool/check.sh` | Un solo comando para personas, agentes y CI (G-P1) |
| Cobertura | Un script propio, `tool/coverage_gate.dart`, sobre los reportes que dejan `flutter test` y `dart test` | Aplica un mínimo por paquete y otro por archivo, con una lista explícita de lo que no cuenta (AC-E11). `very_good test` no puede hacer ninguna de las dos cosas en una corrida; ver "Verificado" |

Dependencias previstas:

- **Dominio:** `equatable` y `meta`.
- **Datos:** `http`, `drift`, `json_annotation`.
- **Sistema de diseño:** Flutter y `material_ui`, el paquete donde vive Material desde Flutter 3.47. El import antiguo está obsoleto (G-U5).
- **App:** `material_ui`, `bloc` para los Cubits, `flutter_bloc` para las pantallas, `go_router`, `drift_flutter` y `connectivity_plus`. Las dos últimas son plugins y solo se usan en `lib/app/`.
- **Desarrollo:** `build_runner`, `json_serializable`, `drift_dev`, `go_router_builder`, `bloc_test`, `alchemist`, `integration_test`.

El andamiaje añadió las que esta lista no nombraba: `flutter_localizations` e `intl`, que `gen-l10n` exige en la app; y, de desarrollo, `very_good_analysis`, `bloc_lint` y `mutation_test`, ya elegidas en las tablas, `bloc_tools`, que trae el comando `bloc lint`, y `yaml`, con el que el test de arquitectura lee los `pubspec.yaml`. El bloque de datos añadió `fake_async`, de desarrollo y solo en `pokedex_data`: sus tests cuentan los 10 segundos del tiempo máximo y comprueban que una cancelación actúa sin que pase el tiempo, sin esperar de verdad. Ya venía resuelta como dependencia de `flutter_test`.

El bloque de plataforma añadió `fetch_client` 1.2, solo en `lib/app/`. Es el cliente de `http` sobre `fetch` del navegador que deja elegir el modo de caché de cada petición, y la app lo necesita para que en Web ninguna respuesta salga de la caché del navegador ([0003](0003-cache-policy.md)). El cliente de `http` no tiene esa opción, y escribir uno propio sobre `fetch` sería reimplementar las cancelaciones y el streaming que este ya trae. Lo publica un editor verificado en pub.dev, con licencia ISC y unas 95.000 descargas al mes; en Android e iOS no se usa. El mismo bloque declaró en la app `drift`, `http` y `sqlite3`, que ya venían resueltas por el paquete de datos: con ellas `lib/app/` arma la base en memoria y el cliente de cada plataforma.

Por qué se mantiene `http` y no se pasa a un cliente con interceptores: el cliente de la API es una sola clase detrás de un contrato, así que cambiarlo no toca nada más. Es la única elección de esta tabla que resulta barata de migrar.

## Decisión: niveles de prueba

| Nivel | Qué asegura | Herramienta |
|---|---|---|
| Dominio y datos | Id desde la URL, mapeo del detalle con respuestas reales recortadas, política de vigencia, esquema y migración, tope de imágenes, fin de lista, 404 | `test`, con un cliente falso escrito a mano y SQLite real en memoria |
| Cubits | Carga inicial, bloqueo de doble paginación, revalidación que no bloquea, fallo de página que conserva ítems, reintento manual y automático, estados del detalle | `bloc_test` |
| Widgets | Cada estado muestra lo que debe, layout según el ancho, scroll que dispara la carga, relleno en pantalla ancha, navegación por URL, textos en dos idiomas | `flutter_test` |
| Accesibilidad | Tamaño de los elementos pulsables, etiquetas y contraste, en claro y en oscuro | Las guías de accesibilidad de `flutter_test` |
| Golden | Componentes de `app_ui` y todos los estados de cada pantalla en tres tamaños (390×844, 844×390 y 1280×800), en claro y en oscuro | `alchemist` |
| Arquitectura | Reglas G-A1 a G-A7, G-U1 y G-U3 a G-U5 | Test que revisa imports y `pubspec.yaml` |
| Punta a punta | El flujo de AC-E10 contra una API falsa, en Chrome, en un simulador de iOS y en un emulador de Android | `integration_test` y `flutter drive`. En Chrome, con chromedriver |
| Calidad de los tests | Que detecten errores reales en datos y Cubits | `mutation_test` |
| Manual | Sin conexión en Chrome, Safari y Firefox, build de release en Android, giro del dispositivo, lector de pantalla | Lista de verificación en `docs/` |

El cliente de la API se sustituye por un doble escrito a mano, como recomienda la guía oficial de Flutter: obliga a que la interfaz sea clara. La base de datos no se sustituye: los tests usan SQLite real en memoria, así que prueban las consultas de verdad.

**Orden de trabajo.** En dominio, datos y Cubits, primero el test que falla, en su propio commit `test:`, y después el commit que lo hace pasar (G-T4). Así el historial muestra el ciclo completo y no solo el resultado. Los tests de widgets se escriben en el mismo bloque que su pantalla, y los golden cuando la pantalla ya existe (G-T5). Cada test nombra el criterio que cubre (G-T2).

**Golden tests.** `alchemist` produce dos juegos:

- Los de CI reemplazan el texto por bloques, lo que elimina la mayor diferencia entre sistemas. Aun así las formas suavizadas y las imágenes pueden variar entre un Mac y un Linux, así que se generan y se comprueban solo en macOS. Son los que se versionan.
- Los de plataforma, con texto real, se generan en local para revisar a ojo y no se versionan.

Una imagen agrupa todos los estados de una pantalla en un tamaño y un tema. Las imágenes de Pokémon se sustituyen por un relleno generado y las animaciones se congelan en un instante fijo. En el primer bloque se sube un golden trivial para confirmar que CI y el equipo local producen la misma imagen.

Quien corra `tool/check.sh` en Linux o Windows ejecuta todo menos los golden, y eso mismo hace CI. El README lo dice.

**Cobertura.** CI exige 100 % en dominio y datos y 90 % en la app y el sistema de diseño, y ningún archivo por debajo de 80 % (G-T6). Se mide sin los golden tests (G-T3): un golden comprueba cómo se ve algo, no cómo se comporta. No cuentan el código generado, las traducciones generadas ni los archivos que solo declaran tablas: `drift` no registra ejecución en esas declaraciones aunque las tablas se usen. Las vistas previas de `app_ui` sí cuentan: los tests dibujan cada una en los dos temas, y una que lanza un error o que nadie dibuja baja la cobertura.

**Código que solo compila para Web.** La composición elige el código de cada plataforma con un import condicional. Lo de Web, en archivos que terminan en `_web.dart`, no compila en la máquina virtual donde corren los tests y Chrome no mide cobertura. Por eso se prueba de otra forma, y ninguna parte se salta en silencio:

- Su test se llama como él, `*_web_test.dart`, y lleva `@TestOn` con un navegador: la corrida normal lo salta. `tool/check.sh` encuentra esos tests por el nombre, no por lo que diga su `@TestOn`, y los corre en Chrome. Si hay código de Web y ningún test que correr, o no hay Chrome, falla. CI comprueba que Chrome está antes de empezar.
- El mínimo de cobertura no mide esos archivos, pero exige que un test de navegador importe cada uno (AC-E11). Los imports se leen como directivas, sin comentarios: uno escrito en un comentario no cuenta.
- **Límite conocido: no hay cobertura de Chrome para el código de la app.** Con Flutter 3.50.3, `flutter test --platform chrome --coverage` no escribe ningún reporte y sale con código 1. `dart test -p chrome --coverage-path` sí cubre el código propio de un paquete de Dart puro (en `pokedex_domain` da 22 de 22 líneas de `pokemon_detail.dart`), pero sobre los archivos de Web de la app no da ninguna línea de su `lib/`. Por eso un test de navegador que importa su archivo sin ejercitarlo pasa, y lo que lo impide es la revisión. Lo cambiaría que Flutter reporte las líneas de `lib/` en Chrome, o sacar el código de Web que no usa Flutter a un paquete de Dart puro, donde la cobertura de Chrome ya funciona; entonces el mínimo usaría esa cobertura en lugar de la regla del import.
- El código de cada plataforma vive solo en `lib/app/` ([0001](0001-architecture.md)): un archivo `*_web.dart`, o un import condicional, en cualquier otro lugar del `lib/` de la app o de un paquete hace fallar `tool/web_imports.dart` (G-A8). Por eso el paso de Chrome mira solo la app.
- **Ningún test se salta** (G-T9). Un test saltado pasa sin probar nada, así que cada corrida de `tool/check.sh`, en la máquina virtual y en Chrome, escribe un reporte y `tool/skipped_tests.dart` falla si alguno nombra un test saltado, con su archivo y su nombre. Un golden que la corrida deja fuera por su etiqueta, o un archivo cuyo `@TestOn` no es la plataforma de la corrida, no se cargan y no cuentan.
- Que nada nativo llegue al build de Web lo comprueba `tool/web_imports.dart`: sigue los imports desde `lib/main.dart`, toma la rama de Web de cada import condicional y falla con `dart:io`, `dart:ffi`, el SQLite nativo de `drift` o el cliente de `dart:io` (G-A8). El análisis y los tests no lo ven, porque corren donde todo eso existe, y `dart:io` hasta compila para Web y falla al ejecutarse. Lee solo el código del workspace: los paquetes de pub.dev eligen sus plataformas solos, y el build de Web de la vista previa los compila.

**Punta a punta.** Un solo flujo, `integration_test/app_test.dart`, el mismo archivo en las tres plataformas (AC-E10): abre el listado, baja hasta que llega la tercera página, abre un detalle, pasa de barras a radar y de vuelta, vuelve al listado en el mismo lugar, se queda sin red y sigue viendo el listado guardado, el aviso y el detalle visitado, baja hasta el pie que pide conexión y, al volver la red, ve llegar la página siguiente sin tocar nada (AC-O10). En un teléfono vuelve con el botón de volver; con dos paneles, que es lo que muestra Chrome, con el volver del sistema.

- **API falsa, dentro de la app.** `integration_test/helpers/fake_network.dart` reemplaza la red en su borde: el cliente HTTP, con el `MockClient` del paquete `http`, que ya era dependencia, y el plugin de conectividad, con uno que informa lo que la red falsa dice. Responde PokéAPI con 200 Pokémon generados y el servidor de imágenes con un píxel (G-U2). El test arma la app con `Dependencies.compose`, la misma composición que usa la app, así que todo lo que hay por encima del cliente es lo que se publica: el cliente de PokéAPI, el repositorio, la base, los Cubits y las pantallas.
- **Por qué no la API real.** Lo exige G-T7, y además el flujo tiene que quedarse sin red cuando quiere: un test no puede cortar la red de un simulador ni la de Chrome, y la API real haría depender el resultado de su disponibilidad y de sus datos.
- **Por qué no un servidor falso en el equipo.** Cada plataforma lo alcanza en otra dirección (`10.0.2.2` desde el emulador de Android), Chrome pediría CORS y la dirección de PokéAPI es fija en `pokedex_data`. Lo que el flujo deja fuera, el cliente HTTP de cada plataforma, ya tiene sus tests en `test/platform/`.
- **Una base en memoria por corrida.** Cada corrida empieza vacía, así que la segunda no abre lo que guardó la primera. La base del dispositivo, con su worker en Web, la cubren los tests de plataforma y la lista manual del bloque de Web sin conexión.
- **Sin esperas fijas.** Cada paso espera lo que muestra la pantalla, con un límite de 30 segundos que solo convierte una espera eterna en un fallo que dice qué faltó. Los finders buscan los componentes por tipo y por sus textos traducidos, que el test lee de la propia app: el flujo pasa en cualquier idioma.
- **Cómo se corre.** `tool/check.sh --e2e` lo corre en Chrome: arranca chromedriver, espera a que escuche y llama a `flutter drive -d web-server`. `tool/check.sh --e2e <id>` lo corre en un simulador o un emulador ya arrancado, y con `--profile`, en un build de profile, el que usa el emulador de Android: pesa la cuarta parte y corre más rápido. Un simulador de iOS solo corre builds de debug.

**Mutation testing.** La cobertura dice que un test pasó por una línea; no que fallaría si la línea cambiara. `tool/mutation.sh` corre `mutation_test` sobre `pokedex_domain`, `pokedex_data` y los Cubits de la app (AC-E8): cambia el código de a un cambio, un mutante, y corre los tests de ese objetivo, que tienen que fallar. Cada objetivo tiene su configuración en `tool/mutation/`, con los archivos, el comando de tests más estrecho que los cubre y su puntuación mínima. Por debajo de ella `mutation_test` termina en error, y el script se detiene ahí y dice qué objetivo fue. Antes de correr nada comprueba que cada objetivo tenga su configuración: uno sin ella quedaría sin probar. Sus tests, en `test/tool/mutation_test.dart`, lo corren con un `dart` que solo anota cómo lo llamaron.

- **Qué se muta.** Las reglas que trae `mutation_test`, que cambian operadores lógicos, de comparación y aritméticos, niegan condiciones y números, cruzan argumentos y quitan llamadas, y las de `tool/mutation/rules.xml`, que esas no tienen: `true` por `false` y al revés, `<` por `<=` y `>` por `>=`. No se mutan el código generado, las tablas que solo declaran, los datos de las vistas previas que el dominio trae desde el bloque de golden (son datos de muestra, no reglas: sus tests de AC-E7 fijan lo que las pantallas necesitan, como los veinte primeros del índice, los dos tipos de Charizard o la marca de un Pokémon abierto, y los mutantes que sobreviven cambian valores sueltos que ninguna promesa fija; fijarlos uno por uno sería un test que copia los datos), los textos sin interpolación (una URL o un mensaje cambiados son ruido) ni las anotaciones: solo las leen los generadores, y si una cambia el código generado deja de coincidir y `tool/check.sh` falla (G-P3).
- **Con qué tests.** `dart test` en cada paquete de Dart puro y, para los Cubits, `flutter test` de sus tres carpetas `cubit/`, que dura unos 3 segundos. Ahí cada test tiene 10 segundos en lugar de 30, y cada corrida, 120: un mutante que deja un test esperando falla antes, y uno que no deja correr los temporizadores se corta.
- **Mutantes equivalentes.** Los que ningún test puede matar porque el programa hace lo mismo se excluyen en la configuración, cada uno con su razón: que `drift` migre de una versión a esa misma, que nunca pasa, y el primer valor de las banderas de los Cubits que cada operación escribe antes de leer. Una exclusión nueva necesita la misma prueba.
- **Mínimo.** 99 % en dominio y datos, que con menos de cien mutantes por paquete es no dejar ninguno vivo, y 96 % en los Cubits. `mutation_test` cuenta como no detectado al mutante que agota el tiempo, y en los Cubits cinco lo agotan siempre: convierten un reintento en un bucle que nunca termina, así que los tests no pasarían nunca, pero la puntuación los resta. Con ellos la puntuación es 122 de 127, 96,1 %, y un superviviente más la deja en 121 de 127, 95,3 %: con 96 la corrida falla en cuanto aparece uno. `mutation_test` aprueba cuando la puntuación iguala o supera el mínimo.
- **Cuándo corre: antes de etiquetar una versión, no en CI.** Una corrida completa tardó 22 minutos en el equipo de desarrollo: 20 en los Cubits, la mitad de ellos esperando a los cinco mutantes que agotan el tiempo, frente a los dos minutos y medio de `tool/check.sh` en CI. Lo que mide, si los tests detectan errores, cambia despacio y no bloquea un pull request: se comprueba antes de cada versión, junto con la trazabilidad estricta. Lo cambiaría que un pull request pudiera romperlo sin que nadie lo note entre versiones: entonces correría en CI solo sobre los archivos que cambian, que `mutation_test` acepta como argumentos.

**El ícono se dibuja con un script.** `tool/icons.dart` dibuja el ícono con los tokens del diseño, sin ninguna librería, y escribe cada PNG de Android, iOS y Web, el SVG de la pestaña y las capas del ícono adaptativo. Un test compara cada imagen versionada con lo que dibuja el script: volver a un ícono de la plantilla lo pone en rojo.

**Convenciones.** Los tests corren en orden aleatorio, reflejan la estructura de `lib/`, agrupan por clase y por método, usan dobles privados y buscan widgets por tipo. Los modelos de la API usan `json_serializable` con nombres en `snake_case`. La respuesta de detalle, de hasta 500 KB, se decodifica fuera del hilo de la interfaz. Los errores se registran con `dart:developer`, nunca con `print`. La excepción es el punto único de reporte (AC-N5), que escribe con `debugPrint`: `dart:developer` no escribe nada en un build de release ni en la consola del navegador. Estas reglas vienen de las convenciones de Flutter con las que trabaja Jorge y quedan escritas en `docs/conventions.md` ([0008](0008-ai-harness.md)).

## Decisión: integración y entrega

| Tema | Elección |
|---|---|
| Ramas | Una rama corta por bloque del [plan](../../specs/03-plan.md) y un pull request por rama. Se llaman `tipo/descripcion_corta`, en `snake_case` y con tres palabras como máximo (G-P10). Se integran sin aplastar commits (G-P7) |
| Commits | El estándar que Jorge usa en todos sus proyectos: título según Conventional Commits y cuerpo en lista con verbos en pasado, en inglés, sin coautoría, con los criterios entre paréntesis (G-P4). El commit que integra un pull request lleva el título del pull request (G-P11). `tool/check.sh` y CI lo comprueban |
| CI | GitHub Actions. En Linux, un flujo corre `tool/check.sh` completo, sin los golden tests. En macOS, otro corre `tool/check.sh --goldens` cuando un pull request puede cambiar una imagen. El flujo de punta a punta corre con `tool/check.sh --e2e`: en Linux, en Chrome y en un emulador de Android, cuando un pull request puede cambiar la app, y en macOS, en un simulador de iOS, tras cada cambio de `main` y cada semana |
| Demo web | Firebase Hosting, proyecto `pokedex-87220`. Cada cambio en `main` se despliega; cada pull request publica una vista previa con su URL |
| Acceso de CI a Firebase | Sin llave guardada, con federación de identidad entre GitHub y Google, que es lo que recomienda la acción oficial. Si no se puede, una llave de cuenta de servicio como secreto |
| Android | Cada etiqueta `v*` compila un APK de release y lo adjunta a una release de GitHub. Va firmado con la llave de depuración: sirve para instalar y probar, no para una tienda |
| Dependencias | Dependabot para paquetes y acciones |
| Hooks de git | Ninguno propio. El equipo de desarrollo ya tiene uno a nivel de máquina y la barrera es CI |

**Dónde corre cada cosa.** Hasta el 18 de diciembre de 2026 todo `tool/check.sh` corría en macOS, porque ahí se comparan los golden. Ese día, 4 de 12 corridas de CI se cancelaron a los 15 minutos porque GitHub no asignó ningún equipo de macOS, dos de ellas en `main`: la rama principal mostraba una comprobación fallida por una razón que no era el código. Desde entonces:

- La comprobación completa corre en Linux, donde siempre hay un equipo, en cada pull request y en cada cambio de `main`. Ahí `tool/check.sh` deja fuera los golden tests.
- Los golden se comparan solo en macOS, en un segundo flujo que llama a `tool/check.sh --goldens`. Corre solo en los pull requests que pueden cambiar una imagen: los que tocan el código de la app, `packages/app_ui`, los tests y sus imágenes, la configuración de los tests, la versión de Flutter, las versiones de los paquetes, el script o ese mismo flujo.
- La cobertura se mide sin los golden tests en todos los sistemas (G-T3). El mínimo que exige CI en Linux es el mismo que ve quien corre el script en un Mac.
- **El flujo de punta a punta corre en las tres plataformas** (AC-E10), siempre con `tool/check.sh --e2e`. Lo decidió el agente aplicando la regla de Jorge de no recortar alcance (G-P8): ninguno de los tres se quita, y ninguno que dependa de un equipo poco fiable bloquea un pull request.

| Dónde | Flujo | Cuándo | ¿Bloquea? |
|---|---|---|---|
| Chrome, en Linux | `e2e.yml`, trabajo `chrome` | Cada pull request que puede cambiar la app: los que tocan su código, el de los paquetes, sus fuentes, `web/`, `android/`, el flujo y su driver, la versión de Flutter, las versiones de los paquetes, el script o ese mismo flujo | Sí |
| Emulador de Android, en Linux | `e2e.yml`, trabajo `android` | Los mismos pull requests | No, todavía: lleva `continue-on-error`. El trabajo muestra su resultado y el flujo pasa igual |
| Simulador de iOS, en macOS | `e2e-ios.yml` | Cada cambio de `main`, cada lunes y a mano. Nunca en un pull request | No bloquea nada: corre después de integrar |

- **Chrome.** El equipo de Ubuntu de GitHub trae Chrome y el chromedriver de su versión.
- **Android.** Desde 2024 los equipos de Linux de GitHub de los repositorios públicos tienen KVM, que corre el emulador a la velocidad del equipo; una regla de `udev` deja que el usuario del trabajo lo abra. El emulador lo instala, lo crea, espera a que arranque y corre el script la acción `reactivecircus/android-emulator-runner`, fijada a su commit: hacerlo con las herramientas del SDK sería repetir en el flujo unas veinte líneas que la acción ya mantiene, con la espera del arranque incluida. La imagen es `aosp_atd` de la API 30, la que Android hace para pruebas automáticas: sin las apps de un teléfono, es la que más rápido arranca, y 30 es su nivel más antiguo y el más liviano. El flujo corre en profile.
- **Cuándo bloquea Android.** Cuando el trabajo pase diez veces seguidas en pull requests distintos, sin volver a lanzarlo, se le quita `continue-on-error`. Un fallo que no venga del código reinicia la cuenta y se anota aquí con su causa.
- **iOS.** Necesita macOS, el mismo que GitHub asignó tarde 4 de 12 veces, así que no espera ningún pull request. Arranca el primer iPhone que trae el Xcode del equipo, reconocido por su tipo y no por su nombre, y espera a que termine de arrancar. Un fallo se ve en `main` o en la corrida del lunes, y se arregla con un pull request como cualquier otro. Para correrlo a mano en una rama, el flujo tiene que estar ya en `main`: GitHub solo ofrece el botón con los flujos de la rama principal.
- **En iOS, la herramienta de Flutter se parchea.** Flutter 3.50.3 lanza la app en el simulador a la vez que el flujo de registros del que lee la dirección del servicio de la VM, y ese flujo pierde lo que llega antes de estar listo ([flutter/flutter#181771](https://github.com/flutter/flutter/issues/181771)). En un Mac de desarrollo llega a tiempo; en los equipos de GitHub, no: las tres primeras corridas esperaron esa dirección hasta cancelarse, aunque la app ya la había escrito. Flutter lo arregló en su rama principal y ninguna versión estable lo trae todavía. `e2e-ios.yml` le aplica ese arreglo, guardado en `.github/patches/`, y descarga Flutter en vez de usar la caché que comparte con los otros flujos de macOS, para que la herramienta parcheada no llegue a ellos. Cuando `.fvmrc` fije una versión que lo traiga, el parche deja de aplicar y el flujo falla: se borran el paso y el parche.
- **La medida del movimiento no corre en CI.** Ni el emulador ni el Chrome de un equipo de GitHub, que no tiene GPU, miden lo que tarda la app en pintar ([0010](0010-motion.md)).

Ningún flujo de CI llama a otra cosa que `tool/check.sh` (G-P1). En un Mac, `tool/check.sh --no-goldens` corre lo mismo que Linux.

**Hosting.** `firebase.json` publica `build/web` con tres reglas:

- Toda ruta sin extensión se responde con `index.html`, para que recargar una URL de detalle funcione (AC-E6). Un archivo que no existe es un 404: si se respondiera con la app, el navegador la guardaría un año bajo el nombre de un archivo con huella.
- Toda respuesta lleva las dos cabeceras de aislamiento de origen que pide la base de datos ([0003](0003-cache-policy.md)).
- Toda respuesta se revalida en cada carga, salvo los archivos cuyo nombre lleva una huella de contenido, que se guardan un año como inmutables. La regla reconoce la huella en el nombre y no la carpeta: un archivo sin huella, como el motor gráfico, nunca queda inmutable.

`tool/check_hosting.sh` comprueba las tres contra una URL: pide la raíz, un enlace profundo, cada archivo que lista el manifiesto del build y un archivo que no existe. Los dos flujos de despliegue lo corren contra lo que acaban de publicar, y sirve igual contra el emulador de Hosting.

**Flujos.** Las acciones van fijadas por commit, con su versión en un comentario. La versión de la CLI de Firebase también va fijada, en los dos flujos que despliegan. Dependabot no la ve, así que se sube a mano.

| Flujo | Cuándo corre | Qué hace |
|---|---|---|
| `deploy-live.yml` | Cada cambio de `main` | Compila Web y publica en el sitio |
| `build-preview.yml` | Cada pull request | Compila Web y deja el build como artefacto, junto con el número del pull request. No tiene identidad ni secretos |
| `deploy-preview.yml` | Cuando `build-preview.yml` termina bien | Publica ese build en el canal `pr-<número>` y deja en el pull request un comentario con la URL, que reescribe en cada despliegue. El canal caduca a los 7 días del último despliegue |
| `release.yml` | Cada etiqueta `v*` | Compila el APK de release y lo adjunta a la release de la etiqueta. Si la release no existe, la crea |

El build de Web lleva siempre `--wasm`, `--no-web-resources-cdn` y `--web-content-hash` ([0004](0004-offline-on-web.md)).

**Quién ejecuta qué.** El código de los paquetes corre al compilar, así que ningún trabajo que compila tiene con qué publicar. En cada flujo un trabajo compila con permiso de solo lectura y otro publica sin ejecutar nada de lo que el build descargó. Ese segundo es el único con la identidad de despliegue o, en `release.yml`, con permiso de escritura en el repositorio.

**Por qué la vista previa va en dos flujos.** Un pull request corre con su propia copia de los flujos. Si la identidad de despliegue lo admitiera, a una rama le bastaría editar un archivo para publicar en el sitio. Por eso la identidad solo admite a los flujos de despliegue tal como están en `main`, y la vista previa se parte en dos:

- `build-preview.yml` corre con los archivos del pull request y no puede publicar nada.
- `deploy-preview.yml` corre después, y GitHub lo toma siempre de `main`, igual que `firebase.json` y los scripts. Trata el build como datos que pudo escribir cualquiera: no ejecuta nada de él y rechaza lo que no sea un archivo corriente. El nombre del canal lo arma él con el número, así que nada de lo que llega del pull request puede elegir el sitio.

Del número que trae el build exige tres cosas: que esté escrito como lo escribe GitHub, sin ceros a la izquierda, porque `005` sería el pull request 5 con otro nombre de canal; que sea uno de los pull requests que GitHub mismo lista para la corrida que compiló, y si esa lista viene vacía no acepta nada; y que ese pull request siga en el commit compilado. Lo que eso garantiza es que un build solo publica en el canal de un pull request de su propia rama. No distingue entre dos pull requests abiertos desde la misma rama: el build de uno puede publicar en el canal del otro, y los dos salen del mismo commit.

Publica un trabajo que tiene la identidad y no puede escribir nada en GitHub. Comenta otro, que solo puede escribir en el pull request y recibe del primero el número y la URL.

Omite los builds de forks y los de Dependabot, cuyo código nadie ha leído todavía.

**Identidad de despliegue.** GitHub prueba qué repositorio y qué rama corren el flujo, y Google le presta una cuenta de servicio mientras dura el trabajo. `tool/setup_deploy_identity.sh` lo crea todo y se puede correr más de una vez: el proveedor de identidad; la cuenta de servicio con sus roles; el permiso para usarla; y dos variables del repositorio. El proveedor solo admite a los dos flujos que despliegan, `deploy-live.yml` y `deploy-preview.yml`, tal como están en `main`, y reconoce al repositorio por su número, que GitHub no reutiliza. Vive en un grupo de identidades que solo usan los despliegues de este repositorio, porque el permiso confía en cualquier proveedor del grupo.

El script recibe como argumentos la cuenta de Google y el proyecto, y nunca usa los que estén activos en `gcloud`. Antes de cambiar nada lee GitHub y Google. Se niega a seguir si la cuenta de `gh` no administra el repositorio. Después lista lo que va a crear, con la condición completa del proveedor, y pide confirmación. Si el proveedor ya existe con otra condición, o el grupo tiene otros proveedores, muestra la diferencia y pregunta aunque se le pase `--yes`.

**`main` sin protección en el servidor.** Decisión de Jorge: mientras la suya sea la única cuenta que puede escribir en el repositorio, `main` no lleva regla de protección ni ruleset. La condición importa porque quien escribe en `main` decide qué despliegan los flujos. Con un segundo colaborador, proteger `main` va primero. El script no confía en eso, lo comprueba: cuenta las cuentas con permiso de escritura y se niega a crear la identidad si hay más de una y nada protege `main`.

Las dos variables son identificadores, por eso no son secretos:

- `GCP_WORKLOAD_IDENTITY_PROVIDER`: el proveedor donde GitHub cambia su token.
- `GCP_SERVICE_ACCOUNT`: la cuenta de servicio que despliega.

Si falta alguna, los dos flujos que despliegan fallan en su primer paso con un mensaje que lo dice.

La cuenta de servicio recibe lo mínimo para desplegar en Hosting con la CLI de Firebase:

| Rol | Para qué | Quién lo pide |
|---|---|---|
| `roles/firebasehosting.admin` | Publicar en el sitio y en los canales de vista previa | [Roles de Firebase](https://firebase.google.com/docs/projects/iam/roles-predefined-product) |
| `roles/serviceusage.apiKeysViewer` | Firebase lo exige a quien despliega con su CLI | La misma página, en la nota de los roles de Hosting |
| `roles/serviceusage.serviceUsageConsumer` | Desde la versión 15.34.1, la CLI comprueba que la API de Hosting esté activa antes de cada despliegue | [Documentación de la acción](https://github.com/FirebaseExtended/action-hosting-deploy/blob/main/docs/service-account.md) |

La acción lista tres roles más que este proyecto no necesita: `roles/firebaseauth.admin` añade las URL de vista previa a Firebase Authentication, que la app no usa; `roles/run.viewer` es para reescrituras hacia Cloud Run; y `roles/cloudfunctions.developer`, para despliegues que incluyen funciones. Sin el primero, la CLI deja un aviso en cada vista previa y sigue.

**Dependabot.** Revisa cada semana los paquetes de pub y las acciones. Sus commits llevan los tipos `build` y `ci`. El cuerpo de sus mensajes lo escribe Dependabot y nada lo configura, así que de un commit suyo `tool/check.sh` revisa solo el título, y solo cuando no toca más que archivos `pubspec`, de bloqueo o flujos.

**Archivos que ningún compilador lee.** `tool/check.sh` comprueba que los JSON y los YAML del repositorio se puedan leer y que los scripts de `tool/` tengan sintaxis válida (G-P12). En todo YAML bajo `.github/`, que son los flujos y las acciones propias, exige cada acción fijada a un commit, rechaza `write-all` y no deja interpolar una expresión dentro de un script: un título o el nombre de una rama se ejecutarían como parte de él, y por `env` llegan como datos. A cada flujo le exige además declarar sus permisos al inicio, y le prohíbe `pull_request_target`, que corre como `main` a nombre de un pull request.

## Verificado

En un proyecto desechable y en el andamiaje, el 17 de diciembre de 2026:

- **Todas las dependencias resuelven juntas**, en sus últimas versiones y sin relajar ninguna, en un solo `pubspec.lock`. Solo `test` y `analyzer` quedan una versión menor por debajo de la última, porque las fija el SDK.
- **Un comando en la raíz regenera todo el código:** `dart run build_runner build --workspace`. Tarda unos 20 segundos en limpio y 1 cuando no hay cambios.
- **`mutation_test` corre dentro del workspace**, lanzado desde el directorio del paquete. `dart_mutant` no hizo falta.
- **El orden aleatorio funciona** con `flutter test` y con `dart test`, y cada corrida imprime su semilla.
- **La cobertura se exige con un script propio.** `very_good test` aplica un solo mínimo a todo el workspace y no tiene mínimo por archivo, que es lo que pide G-T6. `tool/coverage_gate.dart` lee el reporte de cada paquete y tiene sus propios tests.
- **Las reglas de `very_good_analysis` 11 exigen la sintaxis de constructores de Dart 3.14** (`const new(...)`). Los tres generadores y `bloc lint` la entienden.
- **`bloc lint` se instala con el proyecto.** `bloc_tools` es una dependencia de desarrollo, así que su versión queda en `pubspec.lock` y CI no instala nada global. Ignora los archivos cuya ruta pasa por un directorio oculto, que es donde viven las copias de trabajo de los agentes; ahí `tool/check.sh` analiza una copia.
- **Golden.** La variante de plataforma solo se escribe al actualizar los golden: no se versiona, así que en un clon limpio no hay con qué compararla. El flujo de los golden corre en `macos-26` sobre Apple silicon, igual que el equipo de desarrollo.

En local, el 18 de diciembre de 2026, al pasar CI a Linux:

- **La comprobación pasa sin los golden tests.** En un Mac, `tool/check.sh --no-goldens` termina en verde con la cobertura incluida. `app_ui` queda en 100 % con su test del tema que no es golden.
- **`tool/check.sh --goldens` corre solo los golden** de los paquetes de Flutter, y falla cuando se cambia el color del tema.
- **Los modos del script tienen tests** que lo corren en una copia del repositorio donde `flutter`, `dart`, `git` y `uname` solo anotan cómo se les llamó: así se prueba en un Mac lo que hará en Linux.

En local y sin publicar nada, el 18 de diciembre de 2026, al montar la entrega:

- **El build de Web con `--wasm`, `--no-web-resources-cdn` y `--web-content-hash` compila** con todas las dependencias del andamiaje. Produce la variante de WebAssembly y la de JavaScript. De sus 34 archivos, llevan huella en el nombre los de entrada y los recursos; no la llevan `index.html`, `flutter_bootstrap.js` ni el motor gráfico.
- **El emulador de Firebase Hosting sirve lo configurado.** `/` y `/pokemon/25` responden 200 con `index.html`, y un archivo que no existe, 404. Las dos cabeceras de aislamiento llegan en todas las rutas. `index.html`, `flutter_bootstrap.js` y el motor gráfico llegan con `Cache-Control: no-cache`, y los archivos con huella con `public, max-age=31536000, immutable`. Cuando dos reglas de cabeceras coinciden, gana la última.
- **`tool/check_hosting.sh` detecta una configuración rota.** Pasa contra el emulador y falla contra otros cuatro, cada uno con un fallo sembrado: sin una de las cabeceras y con todo inmutable, sin las cabeceras solo en la raíz, con el manifiesto vacío y con la reescritura de todas las rutas.
- **El APK de release compila con JDK 17** y sale firmado con la llave de depuración: su certificado es `CN=Android Debug`.
- **Los flujos pasan `actionlint` 1.7.12** y un analizador de YAML. Las versiones de las acciones son las últimas publicadas a esa fecha.
- **`tool/check.sh` detecta nueve fallos sembrados** en archivos que antes no miraba: un `firebase.json` inválido, una acción fijada a una rama, `write-all`, `pull_request_target`, un YAML roto, un script con un error de sintaxis, un flujo sin permisos declarados, una expresión del evento dentro de un script y una acción sin fijar dentro de una acción propia.
- **El paso que recibe el build de una vista previa rechaza lo que debe.** Sus tests lo sacan del flujo y lo corren como lo corre GitHub: rechaza un número con ceros a la izquierda, con un comando, de dos líneas, vacío o que diga `live`, uno que GitHub no lista para esa corrida, cualquiera si la lista viene vacía, un enlace simbólico dentro del build y un pull request que ya no está en el commit compilado.
- **La revisión de commits distingue a Dependabot.** En un repositorio de prueba acepta un commit suyo que solo toca `pubspec.lock`, y lo rechaza si además toca `lib/` o si el autor es otro.
- **El script de identidad no se ha corrido.** Sus tests cargan el archivo sin ejecutarlo y llaman a las funciones que deciden: la condición del proveedor, cuándo `main` no es de fiar y qué diferencias tiene un proveedor que ya existe. Lo que hace antes del primer cambio se probó en una copia cuyos `gcloud` y `gh` eran respuestas fijas: se niega sin permiso de administrador, con dos cuentas y `main` sin proteger, y pregunta ante un proveedor distinto aunque lleve `--yes`.
- **Los roles mínimos** salen de la documentación de Firebase y de la acción de despliegue, citadas en la tabla de roles. El código de la CLI anota para qué sirve cada uno de los tres que se omiten, y muestra que el de Authentication solo deja un aviso si falta.
- **`tool/check.sh` pasa en Linux.** Su primera corrida en un equipo de Linux de GitHub pasó en 2 min 23 s, sin instalar nada.
- **La identidad de despliegue existe desde el 18 de diciembre de 2026.** `tool/setup_deploy_identity.sh` se corrió primero sin confirmar, para leer lo que iba a crear, y después de verdad. La organización de la cuenta permite la federación, y el proveedor quedó con la condición esperada: este repositorio, `main` y uno de los dos flujos que despliegan.
- **El primer cambio de `main` con la identidad publicó el sitio.** `tool/check_hosting.sh` pasa contra Hosting real: `/` y `/pokemon/25` responden 200 con las dos cabeceras de aislamiento y sin caché. Un archivo con huella que no existe responde 404 sin caché: no llega como inmutable, al contrario que en el emulador. Abierta en Chrome en `/pokemon/25`, la página queda aislada entre orígenes.
- **La vista previa de un pull request funciona de punta a punta.** El primer pull request posterior a la entrega continua compiló sin credenciales, el flujo que corre con los archivos de `main` publicó lo compilado en su canal y dejó el comentario con la URL, y `tool/check_hosting.sh` pasó contra esa vista previa.
- **Una rama no obtiene la identidad.** Un flujo de prueba en una rama pidió un token y Google respondió `unauthorized_client`: la credencial fue rechazada por la condición del proveedor. La rama de prueba se borró.

En local, el 18 de diciembre de 2026, al armar las dependencias reales:

- **El build de Web con `--wasm` compila con la composición real**: el import condicional deja `dart:io` fuera, y el build produce la variante de WebAssembly y la de JavaScript.
- **Los tests de Chrome corren con `flutter test --platform chrome`** en el equipo de desarrollo, en unos segundos. Su página sirve la carpeta `test/`, así que `test/platform/sqlite3.wasm` es un enlace al de `web/` y la base en memoria del navegador se prueba con el SQLite real. En CI corren en el Chrome que ya trae el equipo de Linux de GitHub; queda por verlo en la primera corrida.
- **Cada verificación nueva se vio fallar.** Un `@Skip` en el test de Web hace fallar la búsqueda de tests saltados. Un `packages/app_ui/lib/src/sown_web.dart` hace fallar `tool/web_imports.dart`. Volver a abrir la base del dispositivo como respaldo hace fallar el test de `Dependencies.open`. Con el `@TestOn` de Web cambiado a `chrome` y el cliente de Web con `RequestCache.forceCache`, la corrida en Chrome falla. Un `lib/app/sown_web.dart` sin test hace fallar el mínimo de cobertura. `drift/native`, `dart:io` o el cliente de `dart:io` en `lib/app/dependencies.dart` hacen fallar `tool/web_imports.dart`. Los PNG de la plantilla en lugar de los dibujados hacen fallar el test del ícono.
- **El APK de release pide el permiso de red**: `aapt2 dump permissions` lista `android.permission.INTERNET`, y el ícono adaptativo, con su capa monocroma para los íconos temáticos.
- **El build de iOS para el simulador compila** con los íconos nuevos y la pantalla de arranque de un solo color, que `ibtool` compila sin avisos.

En local, el 19 de diciembre de 2026, al medir la calidad de los tests con `tool/mutation.sh`:

- **Primera corrida.** Dominio, 19 de 19 mutantes detectados (100 %). Datos, 82 de 87 (94,3 %). Cubits, 122 de 131 (93,1 %), contando como no detectados los cinco que agotan el tiempo.
- **Lo que sobrevivió en datos.** Que pedir una página la tomara por un refresco, y marcara vencidas las demás páginas guardadas: faltaba un test, y ahora uno fija que las demás siguen vigentes (AC-O5). Un valor por defecto que ningún llamador usaba en la petición del cliente: se quitó. Las dos anotaciones de los generadores y la migración de una versión a esa misma son equivalentes y quedaron excluidas.
- **Lo que sobrevivió en los Cubits.** Solo el primer valor de cuatro banderas, `_isRunning`, `_isAsking` y `_hasReconnected` en los dos Cubits, que cada operación escribe antes de leer: equivalentes, excluidas.
- **Corrida final.** Dominio, 19 de 19 (100 %), en 16 segundos. Datos, 83 de 83 (100 %), en 2 minutos 14 segundos. Cubits, 122 de 127 (96,1 %), en 19 minutos 55 segundos; los cinco que faltan son los que agotan el tiempo. En total, 22 minutos 28 segundos, con el equipo ocupado además por otras dos corridas de tests.
- **Tras el bloque de golden.** Sus datos de las vistas previas entraron al dominio y sumaron 34 mutantes, 18 sin detectar: los tests de AC-E7 detectan los otros 16. Los 18 cambian números y tipos sueltos de las escenas, que ningún test del dominio fija ni debe fijar, y no siempre cambian una imagen golden: vaciar los tipos del número 18 pasa los golden. Con ese archivo excluido el dominio vuelve a 19 de 19. Los datos y los Cubits no cambiaron.
- **El mínimo hace fallar la corrida.** Con el dominio probado solo por el test de `PokedexEntry`, 17 de 19 mutantes sobreviven y el script termina con error sin pasar a los demás objetivos.

En local, el 19 de diciembre de 2026, al montar el flujo de punta a punta:

- **El flujo pasa tres veces seguidas en cada plataforma.** En el simulador de iOS, un iPhone 15 Pro con iOS 26.5, en modo debug, con una columna: 3 de 3, entre 16 y 22 segundos cada corrida con el build incremental. En el emulador de Android, un teléfono con Android 16 (API 36), en modo profile: 3 de 3. En Chrome 159: 3 de 3, en modo debug y con dos paneles.
- **En el emulador de Android corre en profile.** El APK de debug pesa 128 MB y no se instala: al emulador le quedan 397 MB libres, ocupados por las apps de otros proyectos, que no se tocaron. El de profile pesa 31 MB.
- **En este equipo no hay chromedriver**, así que `flutter drive` no puede correr en Chrome aquí: falta el chromedriver 159.0.8154 para mac-arm64 de Chrome for Testing, escuchando en el puerto 4444. No se descargó. En Chrome el mismo archivo corrió con `flutter run -d chrome -t integration_test/app_test.dart`, que ejecuta los tests dentro de la app y escribe el resultado en la consola. `tool/check.sh --e2e` tiene sus tests con un chromedriver simulado; su primera corrida real es la de CI.
- **El flujo falla cuando debe.** Sin el reintento de la página cuando vuelve la conexión, falla en su último paso, en el simulador de iOS.
- **Lo que se pudo comprobar de CI sin subir la rama.** `tool/config_files.dart` acepta los dos flujos, y rechaza el de Android con la acción del emulador sin fijar. Cada entrada que el flujo le da a esa acción existe en su `action.yml` del commit fijado, no falta ninguna obligatoria, y `aosp_atd` y `x86_64` están entre los valores que admite. El paso que arranca el simulador corrió en este Mac: eligió un iPhone por su tipo, lo arrancó y esperó, en 5 segundos; por nombre no encontraba ninguno, porque los simuladores de este equipo tienen nombres propios. `tool/check.sh --e2e <id>` pasó en el simulador de iOS. `actionlint` no está instalado y no se descargó, y KVM y el emulador de Linux no se pueden probar en un Mac.

## Por verificar durante la construcción

- Que el paso de `tool/check.sh` que corre los tests en Chrome encuentre Chrome en el equipo de Linux de CI.
- Los tres trabajos del flujo de punta a punta no han corrido en GitHub: sus primeros resultados llegan cuando se suba la rama, y los de iOS, cuando el flujo llegue a `main`. Falta ver que `continue-on-error` deje en rojo el trabajo de Android y en verde su flujo, que es lo esperado, y empezar la cuenta de las diez corridas.
- El APK de una etiqueta, que todavía no ha corrido en GitHub: lo estrena la primera etiqueta de versión.
- Que a un flujo de `main` que no sea uno de los dos que despliegan también le nieguen la identidad. Desde una rama ya se comprobó.
- Que Dependabot actualice el workspace de pub desde la raíz, y que los títulos que escribe pasen la revisión de commits.

## Qué sacrificamos

- Un paso de generación de código y más tiempo de CI.
- Los golden corren en el motor de pruebas, no en Chrome: lo que se ve en Web lo cubren la prueba de punta a punta y la lista manual.
- Los golden solo se comprueban en macOS, y solo cuando un pull request toca algo que puede cambiar una imagen.
- CI ya no corre los demás tests en macOS: una diferencia entre sistemas que no sea de imagen la ve quien corre el script en su Mac, no CI.
- El APK no sirve para publicar en una tienda. Cada corrida de CI genera su propia llave de depuración, así que para instalar una versión sobre otra hay que desinstalar antes la anterior.

## Qué nos haría cambiar

- Colaboradores en Linux o Windows: generar los golden en un contenedor para que cualquiera pueda comprobarlos. Con eso el flujo de los golden vuelve a ser parte de CI en Linux.
- Un fallo que solo aparezca en macOS: correr ahí también la comprobación completa, aunque tenga que esperar equipo.
- Autenticación o reintentos comunes a muchas llamadas: un cliente HTTP con interceptores.
- Publicación en tiendas: firma propia y distribución por los canales de cada tienda.
