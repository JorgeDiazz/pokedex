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
tool/check.sh --e2e     # el flujo de punta a punta en Chrome, con chromedriver
tool/check.sh --e2e <id> [--profile]  # el mismo flujo en un simulador o un emulador
tool/mutation.sh        # mutation testing del dominio, los datos y los Cubits
```

Es el mismo comando que corre CI. Con FVM: `fvm exec tool/check.sh`. Necesita `jq`, que leen los hooks de los agentes y sus tests. Los golden tests se comparan solo en macOS; en Linux y Windows se ejecuta todo lo demás.

El flujo de punta a punta abre el listado, pagina, abre un detalle, vuelve, se queda sin red y la recupera, contra una API falsa ([0007](docs/decisions/0007-toolchain-and-testing.md)). CI lo corre en Chrome y en un emulador de Android en cada pull request que puede cambiar la app, y en un simulador de iOS tras cada cambio de `main`. Mutation testing corre antes de cada versión: en la última corrida, los tests detectaron el 100 % de los mutantes del dominio y de los datos, y el 96,1 % de los de los Cubits.

## Documentación

- [`specs/`](specs/): enunciado, criterios de aceptación, reglas del proyecto y plan de trabajo.
- [`docs/`](docs/): decisiones, supuestos, bitácora, [convenciones](docs/conventions.md) y [matriz de trazabilidad](docs/traceability.md).
- [`AGENTS.md`](AGENTS.md): por dónde empieza quien llega al proyecto, persona o agente.
- [`ai/notes.md`](ai/notes.md): cómo se usó IA en el proyecto.

Proyecto de evaluación, sin relación con Nintendo, Game Freak ni The Pokémon Company.
