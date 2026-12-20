# Convenciones

Cómo se escribe en este proyecto: código, tests, interfaz, commits y ramas. Salen de las convenciones de Flutter con las que Jorge trabaja en sus otros proyectos, adaptadas a lo que aquí ya se decidió. Las reglas con ID y su comprobación están en [02-guardrails.md](../specs/02-guardrails.md); esto es el cómo del día a día. Si una convención choca con una regla o con una decisión, mandan la regla y la decisión, y este archivo se corrige.

## En qué se aparta de las convenciones de origen

| En los otros proyectos | Aquí | Por qué |
|---|---|---|
| Capas de datos y repositorio, sin dominio con ese nombre | Un paquete `pokedex_domain` con entidades, fallos y contratos | [0001](decisions/0001-architecture.md) |
| Bloc con eventos | Cubit, y los Cubits importan `package:bloc`, no `flutter_bloc` | Lo pide el enunciado. [0005](decisions/0005-state-with-cubit.md) |
| `cached_network_image` para las imágenes | No se usa. Las imágenes llegan por el repositorio y se guardan en la base local | No sirve sin conexión en Web. [0004](decisions/0004-offline-on-web.md) |
| `google_fonts` | No se usa. Las fuentes van empaquetadas en la app | Descarga las fuentes en tiempo de ejecución. 0004 |
| `package:flutter/material.dart` | `package:material_ui` | El import antiguo está obsoleto desde Flutter 3.47 (G-U5) |
| Sombras en capas, brillos y texturas | Superficies neutras, sin sombras difusas ni desenfoque. El único color es el del tipo | [0009](decisions/0009-visual-design.md), [0010](decisions/0010-motion.md) |
| Mocks con `mocktail` cuando hacen falta | Dobles escritos a mano, y la base de datos no se dobla | [0007](decisions/0007-toolchain-and-testing.md) |

## Código

- **Estilo.** Effective Dart, con `very_good_analysis` y `bloc_lint`. El análisis termina sin un solo aviso: las notas informativas también cuentan.
- **Formato.** `dart format`, líneas de 80 columnas. Un hook formatea cada archivo al editarlo; `tool/format.sh` lo hace a mano.
- **Constructores.** Se usa la sintaxis de Dart 3.14 que exigen los lints: `const new({this.selectedId, super.key});`.
- **Nombres.** `PascalCase` para tipos, `camelCase` para miembros y `snake_case` para archivos. Sin abreviaturas.
- **Documentación.** `///` en todo lo público: una primera frase que resume y, si hace falta, el porqué. No se repite lo que el nombre ya dice. Sin comentarios al final de una línea de código.
- **Idioma.** Código, comentarios y commits en inglés. Documentos en español.
- **Nulos.** Sin `!`, salvo que el valor esté garantizado en esa misma línea.
- **Dart moderno.** Patrones, records y `switch` exhaustivos donde simplifican. Los estados excluyentes son clases selladas.
- **Tamaño.** Funciones cortas y con un solo propósito. Un `build` largo se parte en widgets privados, no en métodos que devuelven widgets. `const` siempre que se pueda.
- **Errores.** Los fallos de datos son tipos del dominio, no excepciones sueltas. Nada falla en silencio: lo que no se maneja llega al punto único de reporte (AC-N5). Nunca `print`; para trazas, `log` de `dart:developer`.
- **Asincronía.** `async` y `await` para una operación, streams para una secuencia. El JSON del detalle se decodifica fuera del hilo de la interfaz.
- **Modelos de la API.** `json_serializable` con nombres en `snake_case`. Solo los campos que la app usa (G-D3).
- **Código generado.** Se versiona y no se edita a mano (G-P3). Tras cambiar un modelo, una tabla o una ruta: `dart run build_runner build --workspace`. Tras cambiar un `.arb`: `flutter gen-l10n`.
- **Dependencias.** Se añaden con `flutter pub add`. Cada una nueva se clasifica en el test de arquitectura, como compartida o como exclusiva de `lib/app/`, y se justifica en una decisión.

## Arquitectura y estado

El mapa está en la [decisión 0001](decisions/0001-architecture.md) y las reglas, de G-A1 a G-A7.

- **Flujo.** La pantalla llama un método del Cubit. El Cubit pide sincronizar al contrato del repositorio. El repositorio escribe en la base. La base emite por un stream, el Cubit emite un estado y la pantalla se reconstruye.
- **Features.** `lib/<feature>/cubit/` y `lib/<feature>/view/`. No se importan entre sí ni importan las rutas: se componen en `lib/app/` y avisan una selección con una función.
- **Inyección.** Por constructor, armada en `lib/app/`. Sin contenedor.
- **Cubits.** Estados inmutables con igualdad por valor. Una clase única cuando los datos deben sobrevivir a un fallo, como en el listado; clases selladas cuando los estados son excluyentes, como en el detalle. Sin `BuildContext` y sin campos públicos mutables. Un error atrapado se pasa a `addError` para que llegue al reporte.
- **Casos de uso.** No hay, hasta que una misma lógica se repita en dos Cubits.

## Tests

- **Orden.** En dominio, datos, Cubits y scripts, primero el test que falla por la razón correcta, en un commit `test:` propio que queda en rojo. Después, el commit `feat:` o `fix:` que lo hace pasar (G-T4). Los tests de widgets se escriben en el bloque de su pantalla y los golden, cuando la pantalla existe (G-T5).
- **Nombre.** La descripción empieza por el ID que el test ejercita: `test('AC-L9 no dispara otra petición…')`. El ID va en el test, no en su grupo: el script de trazabilidad lee solo la descripción de cada test (G-T2).
- **Citas ciertas.** Un test cita solo lo que ejercita: si se rompe el código del criterio, ese test falla. Una cita de más es cobertura falsa.
- **Estructura.** `test/` refleja `lib/`. Un grupo por clase y, dentro, uno por método. Los tipos se nombran por interpolación: `group(PokedexPage, …)`, `'muestra $PokedexPage'`. Los tests de `tool/` viven en `test/tool/`.
- **Forma.** Preparar, actuar y comprobar, separados por una línea en blanco. Un escenario por test. Todo test comprueba algo, y con matchers: `equals`, `isTrue`, `hasLength`.
- **Dobles.** Privados y escritos a mano (`_FakePokeApi`), nunca compartidos entre archivos. El cliente de la API se dobla; la base de datos no: SQLite real en memoria. Ningún test toca la red (G-T1).
- **Aislamiento.** `setUp` y `tearDown` dentro del grupo, y los objetos mutables se crean en cada test. Los tests corren en orden aleatorio.
- **Widgets.** Se buscan por tipo, no por claves. Se montan en español y en inglés (G-U1) y con las animaciones apagadas (G-T8).
- **Cubits.** Con `bloc_test`: constructor y estado inicial, y por cada método el caso que sale bien y el que falla, con la secuencia completa de estados y las llamadas que recibió el doble.
- **Golden.** Con `alchemist`. Llevan la etiqueta `golden`. Se versiona solo la variante de CI, en `goldens/ci/`, que dibuja el texto como bloques; la de plataforma se genera en local para mirarla y no se versiona. Se generan y se comparan solo en macOS (G-T3): en local, dentro de `tool/check.sh`, y en CI, en un flujo aparte que corre `tool/check.sh --goldens` cuando un pull request puede cambiar una imagen. Una imagen agrupa todos los estados de una pantalla en un tamaño y un tema. Para actualizarlos, en macOS: `tool/check.sh --update-goldens`, que los vuelve a escribir en todos los paquetes; los pasos, con cómo decidir si una diferencia es la buscada, están en la skill `update-goldens`. En `app_ui` y en cada carpeta `view/` de la app las dos variantes salen de dos archivos de test: el de CI dibuja con la fuente de pruebas y nunca ve las fuentes del diseño, y el de plataforma las carga, porque sin ellas no sirve para mirar. Cada componente y cada pantalla se dibujan desde sus vistas previas, así que una vista previa no puede quedar desactualizada.
- **En CI.** `tool/check.sh` corre completo en Linux, sin los golden tests. Para ver en un Mac lo mismo que verá CI: `tool/check.sh --no-goldens`. Un test no puede depender de que el sistema sea macOS.
- **Punta a punta.** Un solo flujo en `integration_test/app_test.dart`, contra la API falsa de `integration_test/helpers/` (G-T7). Cada paso espera lo que muestra la pantalla, nunca un tiempo fijo. `tool/check.sh --e2e` lo corre en Chrome, y `tool/check.sh --e2e <id>`, en un simulador o un emulador, como CI ([0007](decisions/0007-toolchain-and-testing.md)). La medida del movimiento, `integration_test/motion_performance_test.dart`, se corre en profile ([0010](decisions/0010-motion.md)).
- **Cobertura.** 100 % en `pokedex_domain` y `pokedex_data`, 90 % en la app y `app_ui`, y ningún archivo por debajo de 80 % (G-T6). Se mide sin los golden tests: lo que un widget hace lleva su test de widget, aunque ya tenga golden. Lo que no cuenta está listado en `tool/coverage_gate.dart`.
- **Manual.** Lo que ningún test puede comprobar va en [manual-checklist.md](manual-checklist.md), con la forma de comprobarlo. Cada fila dice para qué bloque es evidencia y no vale para otro. Un bloque puede cerrarse con filas pendientes, porque algunas solo se pueden comprobar más adelante. Mientras nadie haga la comprobación, la [matriz de trazabilidad](traceability.md) muestra el criterio como pendiente de verificación manual, tenga test o no.
- **Antes de etiquetar una versión.** `dart run tool/traceability.dart --strict` falla mientras quede una comprobación manual pendiente. Una versión no se etiqueta con ese comando en rojo. Una comprobación que se decide dejar para después pasa a `Pospuesto`, y solo vale mientras los pendientes del README (P-9) nombren su criterio.
- **Evidencia por bloque.** Para un bloque, la evidencia de un criterio es un test que lo nombra y que vive donde el plan dice que viven los tests de ese bloque (columna "Tests" de [03-plan.md](../specs/03-plan.md)), o una fila manual para ese bloque. Un test que lo nombra desde otro bloque sale en la matriz, pero no cierra el bloque: una regla del dominio no es la pantalla que la muestra. Un criterio de dos bloques necesita evidencia en cada uno (AC-H5).
- **Dónde viven los tests de un bloque.** La columna "Tests" del plan nombra carpetas o archivos. La intención es que un bloque no se cierre con el test de otro, así que cuando dos comparten carpeta cada uno nombra sus archivos: los scripts del andamiaje y los del harness están todos en `test/tool/`. Cuando lo que los separa es el tipo de test, el lugar lo dice: los golden de una pantalla viven en su carpeta `view/`, junto a sus tests de widgets, y el bloque de golden cuenta solo los `goldenTest` con `(solo goldenTest)`. Un lugar se compara por carpetas enteras, los de un bloque cerrado tienen que existir, y lo que no sea una ruta es un error.
- **La matriz.** `docs/traceability.md` se genera con `dart run tool/traceability.dart`; no se edita. Se regenera una sola vez, en el último commit de la rama: no hace falta tenerla al día en cada commit. `tool/check.sh` no la escribe: la compara con la que generaría, y si no coinciden lo dice, sigue con los pasos que faltan y termina en rojo. Tiene una sección por criterio y ningún total, así que dos ramas que añaden tests de criterios distintos se integran sin conflicto. Si lo hay, se vuelve a generar; no se resuelve a mano.

## Interfaz

- **Diseño primero.** Ninguna pantalla se implementa sin leer su especificación en `design/`, que llega con el bloque del sistema de diseño ([0009](decisions/0009-visual-design.md)).
- **Tokens.** Colores, tamaños de texto, espaciados, radios, duraciones y curvas salen de `app_ui`. Fuera de ese paquete no hay literales (G-U4, G-U7). Dentro, solo los archivos de `lib/src/tokens/` los escriben: los componentes y el tema los leen de ahí, y un test del paquete lo comprueba, también para anchos y altos. Las vistas previas de `lib/src/previews/` quedan fuera de esa regla: son el escenario de un componente, con el ancho de un teléfono y datos de muestra, no interfaz. La app no las importa, y convertir esas medidas en tokens inventaría tokens que ningún componente usa. El texto usa `AppTextStyles.of(context)`, que da la escala normal o la compacta según el panel, o `Theme.of(context).textTheme`, que lleva los mismos estilos en sus ranuras. Los colores salen de `AppColors.of(context)` y de `AppTypePalette.of(context)`.
- **Componentes.** Lo que se pulsa se construye sobre un componente de `app_ui`, nunca sobre un `GestureDetector` suelto: así mide 48 por 48, tiene foco, teclado y etiqueta. Un panel de poca altura envuelve su contenido en `AppDensity(compact: true)` y los componentes toman solos su tamaño compacto.
- **Fuentes.** Van empaquetadas en `packages/app_ui/assets/fonts/`, como subconjunto. Su `README.md` dice de dónde salen, cómo se produjeron y qué hacer antes de usar un carácter nuevo.
- **Textos.** Ninguno se escribe en un widget (G-U1). Cada cadena se añade a `lib/l10n/arb/app_en.arb` y `app_es.arb` y se lee con `context.l10n`. Los componentes de `app_ui` reciben sus textos por parámetro (G-A6).
- **Tema.** Claro y oscuro, siguiendo al sistema. Los tokens propios son extensiones del tema, para que se interpolen al cambiarlo.
- **Layout.** El corte de 840 px se define en un solo lugar (G-U3). Listas con constructor perezoso. Nada se desborda con el texto del sistema al 200 % (AC-R8).
- **Accesibilidad.** Todo lo pulsable mide y se ve de 48 por 48 px o más, y se mide en un test, no a ojo (G-U10): el área táctil y la superficie que dibuja, ya en pantalla. Sin excepciones: el botón de ícono y el de información son un círculo de 48. Ningún texto baja de 12 px, ni de 11 en compacto, medido como se dibuja: en `app_ui` cada vista previa se dibuja además con las fuentes del diseño, en un archivo de tests aparte, porque la fuente de pruebas es mucho más ancha. Contraste de 4,5 a 1. Cada elemento tiene su etiqueta para lectores de pantalla.
- **Movimiento.** Una sola función de `app_ui` decide si va reducido (G-U8). En las filas del listado no hay desenfoque, máscaras, opacidad ni recortes animados (G-U6).
- **Imágenes.** Sin `Image.network`: los bytes los entrega el repositorio. Toda imagen tiene su relleno para cuando falla (AC-L13). El repositorio no contiene sprites ni arte de Pokémon (G-U2).
- **Navegación.** `go_router` con rutas tipadas, solo en `lib/app/`.

## Commits

```
test(data): expect the id of a Pokémon from its URL

* Added the tests of the id parser for the ids 25 and 10001 (AC-L3, G-D1)
```

```
feat(data): read the id of a Pokémon from its URL

* Added the id parser (AC-L3, G-D1)
* Changed the list mapper to use it
```

- **Título.** `tipo(ámbito): descripción`. Tipos: `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style`, `test`. El ámbito es opcional y va en snake_case. La descripción, en inglés, imperativo y minúsculas, sin punto final; el título entero, de 72 caracteres como máximo.
- **Cuerpo.** Solo una lista con `* `. Cada línea empieza por `Added`, `Fixed`, `Changed`, `Removed`, `Updated`, `Refactored`, `Migrated` o `Deprecated`, y lleva entre paréntesis los criterios o las reglas que cubre. Nada de prosa.
- **Sin firmas.** Ni `Co-Authored-By`, ni `Signed-off-by`, ni atribución a una herramienta. La configuración del proyecto desactiva la que añade Claude Code.
- **Test primero.** Un `feat:` o un `fix:` con lógica va después de un commit `test:` que solo trae sus tests y que queda en rojo: es la prueba de que el test falla sin el código. El commit siguiente lo hace pasar (G-T4).
- **Pin.** Un test que fija un comportamiento que ya existe no puede fallar al llegar: por ejemplo, el que se añade para que una mutación deje de sobrevivir. Ese test no va en el commit `test:` de un par. Va en un commit `test:` propio cuya descripción empieza por `pin`, como `test(pokedex): pin the end of the list after a full page`; sus tests pasan en ese commit y no le sigue un `fix:`. Es el único commit `test:` que puede llegar en verde, y solo vale si rompiendo lo que dice fijar sus tests fallan. Cualquier otro commit `test:` en verde es un hallazgo de la revisión (G-T4).
- **Solo la punta pasa entera.** `tool/check.sh` completo tiene que pasar en el último commit de la rama, y solo ahí. Un par de test primero se comprueba con los tests: en el commit `test:` fallan los nuevos, porque el análisis no encuentra lo que todavía no existe o porque sus comprobaciones no se cumplen; en el commit siguiente pasan. En los commits anteriores al último el paso de trazabilidad queda en rojo, porque la matriz se regenera al final.
- **Con `-m`.** El título se pasa con `git commit -m`, no desde un archivo. Un control del equipo de Jorge lee el comando y rechaza un `feat:` o un `fix:` en una rama sin un `test:` anterior. Si rechaza un commit, falta el del test: no se rodea.
- **Tamaño.** Commits pequeños, uno por cada cosa.
- **Comprobación.** `tool/check.sh` revisa el mensaje de todos los commits que aún no están en `main` (G-P4).

## Ramas y pull requests

- **Nombre.** `tipo/descripcion_corta`: un tipo de commit y una descripción en snake_case de tres palabras como máximo, mejor una o dos. `chore/ai_harness`, `feat/web_offline`. `tool/check.sh` lo revisa (G-P10), también en CI, donde toma el nombre de la rama del pull request. Las ramas de Dependabot están exentas.
- **Una rama por bloque** del [plan](../specs/03-plan.md) y un pull request por rama. Si el bloque anterior no se ha integrado, la rama se apoya en la suya y el pull request lo dice.
- **Pull request.** El título va en formato de commit, porque es el título del commit que lo integra, seguido de su número (G-P11). La descripción cita los criterios que cubre (AC-E13).
- **Integración.** Nadie sube directo a `main`. Se integra sin aplastar los commits (G-P7). Una rama integrada no se borra mientras otro pull request se apoye en ella.

## Harness de IA

Lo que el repositorio trae para los agentes está en la [decisión 0008](decisions/0008-ai-harness.md). Lo que conviene saber al trabajar:

| Pieza | Dónde | Qué hace |
|---|---|---|
| Guardia de edición | `.claude/hooks/guard_edit.sh`, que llama a `tool/editable.sh` | Bloquea la edición a mano de código generado, imágenes golden y la matriz de trazabilidad, y dice qué comando los regenera |
| Formato | `.claude/hooks/format_dart.sh`, que llama a `tool/format.sh` | Formatea cada archivo Dart recién editado |
| Cierre de turno | `.claude/hooks/stop_check.sh`, que llama a `tool/check.sh --quick` | Si el formato o el análisis fallan, le devuelve el resultado al agente una vez. Si el agente vuelve a cerrar, lo deja. Nunca corre tests |
| Revisor | `.claude/agents/reviewer.md` y `tool/review_copy.sh` | Revisa un bloque sin haberlo escrito y siembra violaciones en una copia |
| Skills | `.claude/skills/` | `add-criterion`, `close-block`, `add-api-model`, `change-db-schema` y `update-goldens` |
| Servidor MCP | `.mcp.json` | El oficial de Dart y Flutter: análisis, tests y pub.dev |
| Revisión en CI | `.github/workflows/agent-review.yml` | Un agente comenta cada pull request. No bloquea |

- **Las comprobaciones viven en `tool/`.** Los hooks y las skills solo las llaman (G-H2). Los hooks leen su entrada con `jq`, y sus tests fallan si no está instalado.
- **El harness prohíbe; no concede.** `.claude/settings.json` no lleva reglas `permissions.allow`. Qué puede ejecutar un agente sin preguntar lo decide cada persona en su propia configuración.
- **Sin coautoría.** `attribution.commit` vacío en `.claude/settings.json`.
- **Para validar la app en ejecución**, las herramientas que Jorge usa siempre: `marionette_mcp` en el emulador de Android y en el simulador de iOS, y `mcp_flutter`, fijado en su versión estable v3.1.0, en Web. No están en `.mcp.json`: cada quien las registra en su equipo.
- **Otro agente o ninguno.** Con un agente distinto de Claude Code se pierden los hooks, no las comprobaciones: todo se puede hacer a mano con los scripts de `tool/` (G-H3).
