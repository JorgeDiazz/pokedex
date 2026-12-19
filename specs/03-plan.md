# 03. Plan de trabajo

Tres decisiones de Jorge, del 17 de diciembre de 2026, ordenan este plan:

1. El trabajo se reparte entre el jueves 17 y el domingo 20 de diciembre.
2. El tiempo no es motivo para quitar ni rebajar un criterio (G-P8). Por eso este archivo no tiene lista de recortes.
3. Se construye con las prácticas de un proyecto grande, porque migrar después cuesta más ([0001](../docs/decisions/0001-architecture.md)).

**Sobre el día de la prueba.** El enunciado pide como máximo un día de desarrollo efectivo (T-1). Se anota el tiempo efectivo real de cada bloque en la columna "Real", y el README lo reporta tal cual, separando preparación de construcción. Si la suma pasa de un día, el README lo dice.

## Cómo se cierra cada bloque

Cada bloque es una rama y un pull request (G-P7). Se cierra cuando:

- `tool/check.sh` pasa en local y en CI.
- El agente revisor lo comparó con los criterios y las reglas (AC-H4).
- El pull request cita los criterios que cubre y quedó integrado.
- Se anotó el tiempo real y lo aprendido: un error repetido pasa a ser regla, hook o lint (G-P6).
- La [bitácora](../docs/journal.md) y `ai/notes.md` recogen lo decidido y lo corregido en el bloque (G-P9).

Anotar el tiempo real es lo que marca el bloque como cerrado para la comprobación de trazabilidad (AC-H5). La columna "Tests" de cada tabla dice dónde viven los tests del bloque: carpetas o archivos, entre comillas invertidas y separados por comas. Solo un test que vive ahí, o una fila de la lista de verificación manual para ese bloque, es evidencia de un criterio. Un test que nombra el criterio desde otro bloque no lo cierra. Cuando dos bloques comparten carpeta, cada uno nombra sus archivos, o limita el tipo de test: `(solo goldenTest)` cuenta únicamente los golden. Los lugares de un bloque cerrado tienen que existir.

## Jueves 17: cimientos

| Bloque | Rama | Qué incluye | Criterios | Tests | Real |
|---|---|---|---|---|---|
| 0. Preparación | `docs/specification` | Especificación, verificaciones contra la API, entorno (Flutter 3.50.3, repositorio, proyecto de Firebase) diseño de pantallas y prototipos de la dirección visual. Es el primer pull request del repositorio | | | |
| 1. Andamiaje | `chore/scaffold` | Primero, resolver juntas todas las dependencias. Proyecto Flutter para Android, iOS y Web. Workspace con `pokedex_domain`, `pokedex_data` y `app_ui`. Lints, generación de código, `tool/check.sh` y el trabajo de CI en macOS que lo corre. Test de arquitectura. Arranque con el punto único de reporte de errores. Un golden trivial para comprobar que CI y el equipo local coinciden | AC-R1, AC-E3, AC-E5, AC-E11, AC-E13, AC-N5 | `test/app/bootstrap_test.dart`, `test/app/error_reporting_test.dart`, `test/main_test.dart`, `test/l10n/`, `test/architecture/`, `test/tool/commit_messages_test.dart`, `test/tool/coverage_gate_test.dart` | 1 h 35 min: 1 h 01 de construcción y 34 min de correcciones tras la revisión |
| 2. Entrega continua | `ci/delivery` | Despliegue del demo en cada cambio de `main`, vista previa por pull request y APK por etiqueta. Hosting con reescritura de rutas y cabeceras de aislamiento desde el primer despliegue. La app vacía queda publicada desde el primer día | AC-E6, AC-E12 | `test/tool/deploy_preview_test.dart`, `test/tool/setup_deploy_identity_test.dart`, `test/tool/config_files_test.dart` | 56 min: 20 min de construcción y 36 min de correcciones, 24 tras las dos revisiones y 12 de reacomodar la rama sobre lo que se integró después |
| 3. Harness de IA | `chore/ai_harness` | `AGENTS.md`, `CLAUDE.md`, convenciones, hooks, agente revisor, servidor MCP, script de trazabilidad con la lista de verificación manual, revisión automática de pull requests y `ai/notes.md`. Skills de añadir un criterio y de cerrar un bloque | AC-H1 a AC-H8 | `test/harness/`, `test/tool/agent_instructions_test.dart`, `test/tool/branch_name_test.dart`, `test/tool/editable_test.dart`, `test/tool/review_copy_test.dart`, `test/tool/traceability_test.dart` |1 h 43 min: 53 min de construcción y 50 min de correcciones, 22 de reordenar los commits a test primero y 28 tras la revisión |
| 4. Verificaciones de riesgo | no se integra | Pruebas desechables de lo que aún no está comprobado: base de datos en Chrome con y sin conexión, build con `--wasm`, service worker, dos rutas que construyen una misma página, prueba de punta a punta en Chrome, iOS y Android, y señal de conexión en Chrome. El resultado se anota en las decisiones | | | |

## Viernes 18: datos y estado

| Bloque | Rama | Qué incluye | Criterios | Tests | Real |
|---|---|---|---|---|---|
| 5. Dominio | `feat/domain` | Entidades, fallos tipados y contratos | AC-N2 | `packages/pokedex_domain/test/` |31 min: 17 de construcción y 14 de correcciones tras la revisión del contrato |
| 6. Datos | `feat/data` | Cliente de PokéAPI con modelos generados, base de datos con esquema versionado y su test, repositorio, imágenes con tope. Al cerrar, las skills de añadir un modelo de API y de cambiar el esquema (AC-H2) | AC-L1, AC-L3, AC-L4, AC-O5 a AC-O7, AC-O9, AC-O12, AC-N1, AC-H2 | `packages/pokedex_data/test/` | 1 h 39 min: 43 min de construcción y 56 min de correcciones, 38 tras la primera revisión, con el cambio del contrato a intentos de red, y 18 tras la segunda |
| 7. Cubits | `feat/cubits` | Listado, detalle y conexión. Actualizar y regreso de la red | AC-L5 a AC-L12, AC-L14, AC-D1 a AC-D3, AC-O1 a AC-O3, AC-O8, AC-O10, AC-S1, AC-S2, AC-N4 | `test/pokedex/cubit/`, `test/pokemon_detail/cubit/`, `test/connection/cubit/` | 1 h 30 min: 31 min de construcción y 59 min de correcciones, 16 tras la primera revisión, 27 tras la segunda, 11 tras la tercera y 5 de dos tests más tras la cuarta |

## Sábado 19: interfaz

| Bloque | Rama | Qué incluye | Criterios | Tests | Real |
|---|---|---|---|---|---|
| 8. Sistema de diseño | `feat/app_ui` | Tokens y pantallas del diseño exportados a `design/`. Tokens de color, tipografía, espaciado y movimiento. Colores de los 18 tipos con su test de contraste. Tema claro y oscuro, componentes compartidos, sus vistas previas y sus golden | AC-U1, AC-U4, AC-M4, AC-M5, AC-E7 | `packages/app_ui/test/` | 2 h 28 min: 1 h 30 min de construcción, con las dos fuentes empaquetadas como subconjunto, y 58 min de correcciones, 33 tras la primera revisión y 25 tras la segunda, que incluyen el botón de ícono y el de información a 48 |
| 9. Pantallas | `feat/screens` | Listado y detalle con todos sus estados y su motivo, filas marcadas, estadísticas en barras con radar alternativo, actualizar, entradas escalonadas, llegada del color, respuesta háptica, traducciones, accesibilidad, tests de widgets y vistas previas de cada estado | AC-L2, AC-L5 a AC-L15, AC-D1 a AC-D3, AC-D6, AC-D7, AC-O1, AC-O3, AC-O4, AC-O8, AC-I1, AC-I2, AC-R8, AC-R9, AC-U3, AC-M2, AC-M3, AC-M7, AC-E7 | `test/pokedex/view/`, `test/pokemon_detail/view/`, `test/connection/view/` | 3 h 32 min: 1 h 32 min de construcción, con las vistas previas de cada estado y su revisión contra el prototipo, y 2 h de correcciones tras la revisión, con dos rebases sobre el sistema de diseño |
| 10. Navegación y dos paneles | `feat/navigation` | Rutas tipadas, layout de dos paneles con su portada, vuelo del sprite al abrir y al volver, teclado y puntero, título de la pestaña y ancla del primer ítem visible | AC-D4, AC-D5, AC-R2 a AC-R7, AC-R10, AC-M1 | `test/app/routes_test.dart`, `test/app/view/` | 4 h 5 min: 50 min de construcción, con el vuelo del sprite en `app_ui`, 15 min de verificación en Chrome sobre un build de release, 2 h 35 min de correcciones tras las revisiones, con el orden de Tab por panel, la franja de la barra de desplazamiento, la vista previa de la portada, el foco en el nombre, el foco que se queda en un detalle que cambia, AC-R10 y el historial rehecho, y 25 min de rebase sobre los dos tipos de la fila, `PosterArt` y la web sin conexión |
| 11. Golden de pantallas | `test/goldens` | Cada pantalla en tres tamaños, en claro y en oscuro. Al cerrar, la skill de actualizar los golden (AC-H2) | AC-E4, AC-H2 | `test/pokedex/view/` (solo goldenTest), `test/pokemon_detail/view/` (solo goldenTest), `test/app/view/` (solo goldenTest) | 1 h 21 min: 16 de construcción, con la hoja de cada pantalla desde sus vistas previas y la espera de sus sprites, 6 de dos correcciones que revelaron los golden, cada una con su test en rojo: las etiquetas partidas del interruptor de las estadísticas junto al listado en un teléfono de lado y la página de una dirección que no es ruta, que no tomaba los tamaños compactos, 14 de la skill de actualizar los golden, seguida dos veces en copias desechables, 6 de verificación y 39 de correcciones tras la revisión: el pie del listado y las estadísticas del detalle a la vista en cada tamaño, una hoja con el aviso sin conexión, un solo juego de Pokémon para todas las vistas previas, la comprobación de palabras partidas por línea y `tool/check.sh --update-goldens` |
| 16. Datos del diseño | `feat/design_data` | Los dos datos que el prototipo muestra y el contrato no traía: el segundo tipo de una fila marcada y la habilidad oculta. Contrato del dominio, modelo, esquema 2 de la base con una migración que conserva lo guardado en la 1, componentes y pantallas. Además, dos arreglos de la revisión de pantallas: el botón de actualizar en cada plataforma y el arte sobre el texto del detalle compacto | AC-L14, AC-L15, AC-D8, AC-O6, AC-O7, AC-R8 | `packages/pokedex_domain/test/src/design_data_test.dart`, `packages/pokedex_data/test/src/design_data_test.dart`, `packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart`, `packages/app_ui/test/src/widgets/entry_row_types_test.dart`, `test/pokedex/view/pokedex_view_types_test.dart`, `test/pokedex/view/pokedex_view_platform_test.dart`, `test/pokemon_detail/view/pokemon_detail_view_hidden_ability_test.dart`, `test/pokemon_detail/view/pokemon_detail_view_artwork_test.dart` | 1 h 25 min: 24 min de construcción y 1 h 01 min de correcciones tras dos revisiones: 42 min la primera, con el historial rehecho sobre la plataforma, la migración en una transacción, los tests del bloque en archivos propios y la fuga del tema entre tests, y 19 min la segunda, con la regla del arte medida sin orden de pintado y el paso de la migración que se puede repetir |

## Domingo 20: plataforma y entrega

| Bloque | Rama | Qué incluye | Criterios | Tests | Real |
|---|---|---|---|---|---|
| 12. Plataforma | `feat/platform` | Nombre, ícono y pantalla de arranque. Permiso de red en Android. Se amplió con la composición de las dependencias reales en `lib/app/`: la base del dispositivo, que abre en 30 segundos o cae a una en memoria, con su estado de almacenamiento y un aviso mientras es temporal; el cliente HTTP de cada plataforma, que en Web no usa la caché del navegador; el JSON decodificado fuera del hilo de la interfaz; el monitor de conexión sobre `connectivity_plus`; un solo reloj para el repositorio y el Cubit de conexión, y los proveedores de los tres Cubits, el de conexión creado primero. También el worker y el SQLite de `drift` en `web/`, el script que dibuja el ícono, los tests en Chrome del código que solo compila para Web, la comprobación de que nada nativo llega al build de Web y de que el código de cada plataforma vive solo en `lib/app/` (G-A8), y que ningún test se salte (G-T9) | AC-U2, AC-N3 | `test/platform/`, `test/app/dependencies_test.dart`, `test/app/connectivity_monitor_test.dart`, `test/app/app_scope_test.dart`, `test/app/pokemon_detail_scope_test.dart`, `test/tool/icons_test.dart`, `test/tool/web_imports_test.dart`, `test/tool/skipped_tests_test.dart` | 2 h 35 min: 59 min de construcción y verificación, 1 h 01 min de correcciones tras la primera revisión, con el historial rehecho sobre las pantallas y el almacenamiento temporal con su aviso, y 35 min tras la segunda, con los tests saltados, el código de plataforma fuera de `lib/app/` y el ícono del aviso |
| 13. Web sin conexión | `feat/web_offline` | Service worker propio y build sin CDN. `tool/service_worker.dart` lo escribe en el build desde el manifiesto que deja `--web-content-hash`, el arranque de `web/` lo registra, los dos flujos que compilan Web lo corren después del build y la comprobación del hosting mira sus cabeceras | AC-O4, AC-O11 | `test/web/`, `test/tool/check_hosting_test.dart` | 1 h 45 min: 35 min de construcción y tests, con fallos sembrados en el service worker y en la comprobación del hosting, 25 min de verificación en Chrome sobre el emulador de Hosting y 45 min de correcciones tras dos revisiones, con la marca del arranque, el hosting en el nombre de la caché, la sintaxis del JavaScript de Web comprobada con Node.js y otro origen que responde con CORS en los tests |
| 14. Punta a punta y calidad | `test/e2e` | Flujo completo automatizado en Chrome, iOS y Android, medición de rendimiento del movimiento y mutation testing | AC-E8, AC-E10, AC-M6 | `integration_test/` | |
| 15. Entrega | `docs/readme` | README con las nueve respuestas, lista de verificación manual en Android, iOS, Chrome, Safari y Firefox, video, notas de IA y etiqueta `v1.0.0` | AC-E1, AC-E2, AC-E9, AC-H7 | | |

Si un bloque se alarga, el siguiente empieza más tarde o pasa al día siguiente. No se quita.

## Lo que depende de Jorge

| Qué | Para qué bloque |
|---|---|
| Permiso para hacer commits y subir ramas a `JorgeDiazz/pokedex`, que es público. Concedido el 17 de diciembre | 0 en adelante |
| Subir una vez el commit inicial vacío de la rama principal. Un control de su equipo impide que el agente suba a esa rama | 0 |
| Integrar cada pull request. El agente no integra: deja la rama siguiente apoyada en la anterior para no detenerse | 0 en adelante |
| Permiso para crear la identidad con la que GitHub despliega en Firebase. Concedido el 17 de diciembre | 2 |
| Añadir en GitHub el secreto del agente que revisa los pull requests. Mientras falte, ese paso se omite | 3 (AC-H8) |
| Probar el APK en un Android físico, si quiere verlo en un equipo real | 15 |
