# Pokédex

App de Flutter para Android, iOS y Web que lista los Pokémon de [PokéAPI](https://pokeapi.co/), muestra su detalle y sigue funcionando sin conexión. Es la entrega de una prueba técnica.

**Demo web:** <https://pokedex-87220.web.app>. Se publica sola con cada cambio de `main`.

> **En construcción.** Hoy la app abre una pantalla provisional. El trabajo avanza por bloques, según el [plan](specs/03-plan.md), y este README se completa en el último.

## Cómo correr

Hace falta Flutter 3.50.3, la versión fijada en `.fvmrc`. Con [FVM](https://fvm.app), `fvm use` la instala y los comandos llevan `fvm` delante.

```sh
flutter pub get
flutter run             # Android o iOS, en un emulador o un dispositivo
flutter run -d chrome   # Web
```

No hay pasos de generación de código antes de correr: lo generado está versionado.

## Cómo verificar

```sh
tool/check.sh           # formato, análisis, configuración, lints, código generado, tests, cobertura, trazabilidad, commits y rama
tool/check.sh --quick   # solo formato y análisis
```

Es el mismo comando que corre CI. Con FVM: `fvm exec tool/check.sh`. Necesita `jq`, que leen los hooks de los agentes y sus tests. Los golden tests se comparan solo en macOS; en Linux y Windows se ejecuta todo lo demás.

## Documentación

- [`specs/`](specs/): enunciado, criterios de aceptación, reglas del proyecto y plan de trabajo.
- [`docs/`](docs/): decisiones, supuestos, bitácora, [convenciones](docs/conventions.md) y [matriz de trazabilidad](docs/traceability.md).
- [`AGENTS.md`](AGENTS.md): por dónde empieza quien llega al proyecto, persona o agente.
- [`ai/notes.md`](ai/notes.md): cómo se usó IA en el proyecto.

Proyecto de evaluación, sin relación con Nintendo, Game Freak ni The Pokémon Company.
