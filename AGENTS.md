# Pokédex: guía para quien llega

App de Flutter para Android, iOS y Web que lista los Pokémon de PokéAPI, muestra su detalle y sigue funcionando sin conexión. Es la entrega de una prueba técnica: el alcance de producto es pequeño y la ingeniería es la de un proyecto grande. Se construye por bloques, en buena parte con agentes, y todo lo que se promete tiene un ID y una comprobación.

Esta guía es corta a propósito. No repite la especificación: dice dónde está y qué es lo que más se rompe.

## Lee antes de tocar nada

En este orden:

1. [specs/00-brief.md](specs/00-brief.md): lo que pide la prueba, con un ID por requisito.
2. [specs/01-acceptance.md](specs/01-acceptance.md): los criterios de aceptación. "Terminado" significa cumplirlos.
3. [specs/02-guardrails.md](specs/02-guardrails.md): las reglas del proyecto y cómo se comprueba cada una.
4. [specs/03-plan.md](specs/03-plan.md): los bloques de trabajo, con su rama y sus criterios.
5. [docs/conventions.md](docs/conventions.md): cómo se escriben aquí el código, los tests, la interfaz, los commits y las ramas.
6. De [docs/decisions/](docs/decisions/), las que toca tu bloque: por qué se eligió cada cosa y qué la haría cambiar. La [bitácora](docs/journal.md) cuenta el recorrido.

Si el enunciado o la especificación ya responden una pregunta, no la hagas. Si lo que vas a hacer contradice un criterio o una regla, actualiza la especificación en el mismo pull request, con su razón, o detente y pregunta. Nunca elijas en silencio.

## Dónde está cada cosa

| Ruta | Qué hay |
|---|---|
| `lib/app/` | Arranque, inyección de dependencias y rutas. Es el único lugar que conoce los datos y los plugins |
| `lib/<feature>/` | `cubit/` y `view/` de cada feature. No se importan entre sí |
| `packages/pokedex_domain/` | Entidades, fallos tipados y contratos. Dart puro. Aparte, en `previews.dart`, los Pokémon de las vistas previas |
| `packages/pokedex_data/` | Cliente de PokéAPI, base de datos local y repositorio. Sin Flutter |
| `packages/app_ui/` | Tokens, tema y componentes. No conoce el dominio |
| `design/` | El prototipo aprobado y sus tokens. La interfaz se lee ahí antes de tocarla y tiene que igualarlo |
| `tool/` | La verificación y sus scripts |
| `.claude/` | Hooks, agente revisor y skills |

## Comandos

```sh
tool/check.sh                             # todo lo que corre CI, cerca de un minuto
tool/check.sh --quick                     # solo formato y análisis, tres segundos
tool/check.sh --goldens                   # solo los golden tests, que necesitan macOS
tool/check.sh --update-goldens            # vuelve a escribir las imágenes golden, en macOS
tool/check.sh --no-goldens                # todo menos los golden, como CI en Linux
tool/check.sh --e2e                       # el flujo de punta a punta en Chrome, con chromedriver
tool/mutation.sh                          # mutation testing, antes de etiquetar una versión
tool/format.sh                            # formatea el repositorio
dart run build_runner build --workspace   # regenera modelos, base de datos y rutas
flutter gen-l10n                          # regenera las traducciones
dart run tool/traceability.dart           # regenera docs/traceability.md
flutter run                               # Android o iOS
flutter run -d chrome                     # Web
flutter drive --driver test_driver/integration_test.dart --target integration_test/app_test.dart -d <id>  # el flujo en iOS o Android
```

Hace falta Flutter 3.50.3, fijado en `.fvmrc`, `jq`, que usan los hooks y sus tests, Chrome, donde corren los tests del código que solo compila para Web (`CHROME_EXECUTABLE` si no está en su sitio de siempre), y Node.js, que comprueba la sintaxis del JavaScript de Web. Con FVM, `fvm exec tool/check.sh`. Para un test suelto mientras trabajas, usa `run_tests` del servidor MCP de Dart (`.mcp.json`). Antes de subir la rama, `tool/check.sh` completo: solo la punta tiene que pasarlo entero.

## Cuándo está terminado un bloque

- `tool/check.sh` pasa en la punta de la rama, en local y en CI.
- Cada criterio del bloque tiene un test que lo nombra y que vive donde el plan dice que viven los tests del bloque, o una fila para ese bloque en `docs/manual-checklist.md` si de verdad no se puede automatizar.
- El agente `reviewer` lo revisó sin haberlo escrito, y lo que encontró está corregido.
- El pull request cita los criterios que cubre.
- El tiempo real está en el plan, y lo decidido, en la bitácora y en `ai/notes.md`.

Los pasos exactos están en la skill `close-block`. Para un criterio nuevo, `add-criterion`.

## Lo que más se rompe

1. **Commits.** Título `tipo(ámbito): descripción`, en inglés, imperativo y minúsculas, de 72 caracteres como máximo. El cuerpo es solo una lista con `* ` y un verbo en pasado (`Added`, `Fixed`, `Changed`, `Removed`, `Updated`), con los IDs entre paréntesis. Sin coautoría ni firma de herramientas.
2. **Ramas.** `tipo/descripcion_corta`, en snake_case y con tres palabras como máximo. Nadie sube a `main`: todo entra por pull request.
3. **Test primero, en su propio commit.** En dominio, datos, Cubits y scripts, el test que falla va antes, en un commit `test:` que queda en rojo. Después va el commit `feat:` o `fix:` que lo hace pasar. El par se comprueba con los tests: rojos en el `test:`, verdes en el siguiente. El título del commit se escribe con `-m`: un control del equipo lo lee para exigir ese orden. Si rechaza tu commit, falta el del test.
4. **Tests con nombre cierto.** La descripción del test empieza por el ID que ejercita y no cita criterios que no ejercita.
5. **Capas.** Pantallas y Cubits conocen solo `pokedex_domain` y `app_ui`. Un Cubit importa `package:bloc`, nunca Flutter.
6. **Interfaz.** Material sale de `package:material_ui`. Ningún texto visible, color, tamaño, espaciado, radio ni duración se escribe en un widget: salen de las traducciones y de los tokens de `app_ui`.
7. **Archivos generados.** `*.g.dart`, `lib/l10n/gen/`, las imágenes golden y `docs/traceability.md` no se editan a mano: cambia la fuente y regenera. Un hook lo impide y dice el comando.
8. **Datos personales.** El repositorio es público. Ni identificadores de Apple, ni correos, ni rutas de tu equipo, ni `.planning/`, ni transcripciones.
9. **Una verificación que no viste fallar no está probada.** Si añades una, rompe algo a propósito y mira que se ponga en rojo.
10. **Los controles no se rodean.** Si un hook bloquea un comando, usa lo que el hook indica o `tool/check.sh`, y avisa. El harness puede prohibir; no amplía lo que un agente ejecuta sin preguntar.

Un error que se repite se convierte en una línea de esta lista, en una regla, en un hook o en un lint (G-P6).
