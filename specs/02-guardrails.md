# 02. Reglas del proyecto

Reglas que cumple cualquiera que cambie el código, persona o agente. Cada una dice de dónde sale y cómo se comprueba. Donde la comprobación es automática, la corre `tool/check.sh`, que es lo mismo que corre CI.

Si un cambio contradice una regla o un [criterio de aceptación](01-acceptance.md), hay dos salidas: actualizar la especificación en el mismo pull request, con su razón, o detenerse y preguntar. Nunca se elige en silencio.

## Arquitectura

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-A1 | `pokedex_domain` es Dart puro. Sus únicas dependencias permitidas son `equatable` y `meta` | [0001](../docs/decisions/0001-architecture.md) | Test de arquitectura que lee su `pubspec.yaml` |
| G-A2 | `pokedex_data` no importa Flutter ni ningún plugin de Flutter. Depende de `pokedex_domain`, nunca al revés | 0001 | Test de arquitectura que revisa los imports y el `pubspec.yaml` del paquete |
| G-A3 | En `lib/`, solo los archivos de `lib/app/` importan `pokedex_data` o plugins de plataforma. Las pantallas y los Cubits conocen únicamente `pokedex_domain` y `app_ui` | 0001, AC-S2 | Test de arquitectura que revisa los imports de `lib/` |
| G-A4 | Los Cubits importan `package:bloc`. No importan Flutter ni `flutter_bloc`, y no exponen campos públicos mutables | [0005](../docs/decisions/0005-state-with-cubit.md), AC-S2 | Test de arquitectura sobre las carpetas `cubit/`, y `bloc_lint` con sus reglas recomendadas |
| G-A5 | Ningún widget ni Cubit usa directamente un cliente HTTP o la base de datos. Toda lectura pasa por el repositorio | 0001, P-3 | Test de arquitectura sobre los imports de `lib/` |
| G-A6 | `app_ui` depende solo de Flutter y de `material_ui`. No conoce el dominio ni los datos, y sus componentes reciben por parámetro todo texto visible | 0001 | Test de arquitectura que lee su `pubspec.yaml` |
| G-A7 | Las features de `lib/` no se importan entre sí ni importan las rutas. Se componen en `lib/app/`, y avisan una selección con una función que `lib/app/` conecta a la navegación | 0001 | Test de arquitectura sobre los imports de `lib/` |
| G-A8 | Lo que el build de Web alcanza desde `lib/main.dart`, tomando la rama de Web de cada import condicional, no importa librerías que solo existen en Android e iOS: `dart:io`, `dart:ffi`, el SQLite nativo de `drift` o el cliente HTTP de `dart:io`. El análisis y los tests corren en la máquina virtual, donde todas existen, y no lo ven | [0001](../docs/decisions/0001-architecture.md), [0003](../docs/decisions/0003-cache-policy.md) | `tool/web_imports.dart`, que el test de arquitectura corre sobre la app |

## Datos

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-D1 | El id de un Pokémon sale siempre de la URL del recurso | AC-L3 | Test unitario con ids 25 y 10001 |
| G-D2 | Pintar el listado no llama al endpoint de detalle | AC-L4, A-3 | Test del repositorio que cuenta las llamadas al cliente falso |
| G-D3 | La base guarda solo los campos que la app usa, no respuestas completas de la API | AC-O9 | Test que guarda un detalle real y mide la fila |
| G-D4 | Todo cambio en las tablas sube la versión del esquema, exporta su archivo de esquema y añade su test de migración | AC-O7, [0003](../docs/decisions/0003-cache-policy.md) | Test que falla si el esquema del código no coincide con el último exportado |
| G-D5 | Un dato vigente no se vuelve a pedir a la API | AC-O5 | Test del repositorio con reloj falso |
| G-D6 | La señal de conexión del sistema nunca impide intentar una petición | AC-N4 | Test de Cubit: con la señal en "sin red", reintentar sí llama al repositorio |
| G-D7 | La base de datos local es la única fuente de lo que se pinta. Una respuesta de red se guarda primero y llega a la pantalla desde la base | 0003 | Test del repositorio: el stream solo emite tras escribir en la base |

## Interfaz

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-U1 | Ningún texto visible se escribe dentro de un widget. Todo sale de los archivos de traducción | AC-I1 | Test de widgets que monta las pantallas en español y en inglés. Test de arquitectura que busca textos literales en `view/` |
| G-U2 | El repositorio no contiene sprites ni arte de Pokémon. Las pruebas usan una imagen de relleno generada | [0004](../docs/decisions/0004-offline-on-web.md) | Revisión de código |
| G-U3 | El corte de layout se define en un solo lugar y las pantallas lo leen de ahí | AC-R2, AC-R3 | Test de arquitectura: el número 840 aparece en un solo archivo |
| G-U4 | Colores, tamaños de texto, espaciados y radios salen de los tokens de `app_ui` | 0001 | Test de arquitectura que busca colores y tamaños de texto literales fuera de `app_ui` |
| G-U5 | Material se importa de `package:material_ui`. El import `package:flutter/material.dart` está obsoleto desde Flutter 3.47 y no se usa | [0007](../docs/decisions/0007-toolchain-and-testing.md) | El análisis trata los usos obsoletos como error |
| G-U6 | Ninguna fila del listado usa desenfoque, máscaras, opacidad animada ni recortes animados | [0010](../docs/decisions/0010-motion.md) | Test de arquitectura que busca esos widgets en `view/`. Revisión de código |
| G-U7 | Las duraciones y las curvas salen de los tokens de movimiento de `app_ui` | 0010, AC-M4 | Test de arquitectura que busca duraciones literales fuera de `app_ui` |
| G-U8 | Una sola función de `app_ui` decide si el movimiento va reducido. Ninguna pantalla lee esas banderas del sistema por su cuenta | 0010, AC-M5 | Test de arquitectura sobre el uso de esas banderas |
| G-U9 | No se usan la marca Pokémon, la Poké Ball, el aspecto de consola ni los íconos de tipo de los juegos | [0009](../docs/decisions/0009-visual-design.md) | Revisión de código |
| G-U10 | En teléfono, un control con varias opciones ocupa el ancho disponible y reparte ese ancho entre ellas. Ningún control se dibuja más pequeño que su área táctil | AC-R8, [0009](../docs/decisions/0009-visual-design.md) | Test de guías de accesibilidad de Flutter en cada pantalla, estado y orientación. Test que recorre el tema y rechaza tamaños de texto por debajo del mínimo |

## Pruebas

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-T1 | Ningún test toca la red. El cliente de la API se sustituye por un doble escrito a mano; la base de datos corre en memoria con SQLite real | [0007](../docs/decisions/0007-toolchain-and-testing.md) | Los tests pasan sin conexión |
| G-T2 | El nombre de cada test incluye el ID del criterio que cubre, por ejemplo `AC-L9` | Trazabilidad | Script de trazabilidad (AC-H5) |
| G-T3 | Los golden tests llevan la etiqueta `golden`. Los de CI se generan y se comparan solo en macOS, y se versionan; los de plataforma no se versionan. La cobertura se mide sin los golden tests, en todos los sistemas: un golden comprueba cómo se ve algo, no cómo se comporta | 0007 | `dart_test.yaml`, `.gitignore` y los tests de `tool/check.sh`, en `test/tool/check_test.dart` |
| G-T4 | La lógica de dominio, datos, Cubits y scripts se escribe después de un test que falla por la razón correcta. El test va primero, en un commit `test:` que queda en rojo; después va el commit `feat:` o `fix:` que lo hace pasar. La rama siempre termina en verde | [0007](../docs/decisions/0007-toolchain-and-testing.md), estándar de Jorge | Un control en el equipo de desarrollo rechaza un `feat:` o `fix:` en una rama que no tiene un `test:` anterior. Revisión del historial |
| G-T5 | Los tests de widgets se escriben en el mismo bloque que la pantalla que prueban. Los golden se generan cuando la pantalla ya existe | 0007 | Revisión al cerrar cada bloque |
| G-T6 | La cobertura no baja de 100 % en `pokedex_domain` y `pokedex_data` ni de 90 % en la app y `app_ui`, y ningún archivo queda por debajo de 80 % | AC-E11 | `tool/check.sh` falla por debajo del mínimo |
| G-T7 | La prueba de punta a punta usa una API falsa incluida en el repositorio, nunca la real | AC-E10 | Revisión de código. La prueba pasa sin conexión |
| G-T8 | Los golden y los tests de widgets corren con las animaciones apagadas, para capturar cada pantalla en reposo | 0010 | Configuración común de los tests |
| G-T9 | Ningún test se salta. Un test saltado pasa sin probar nada, en la máquina virtual y en Chrome. Los golden que una corrida deja fuera por su etiqueta, y los archivos cuyo `@TestOn` no es la plataforma de la corrida, no cuentan como saltados: no llegan a cargarse | Decisión de Jorge | `tool/check.sh` da a cada corrida de tests un reporte y `tool/skipped_tests.dart` falla si alguno nombra un test saltado |

## Proceso

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-P1 | `tool/check.sh` corre formato, análisis, `bloc_lint`, código generado al día, tests de cada paquete, cobertura, trazabilidad y formato de los commits que aún no están en `main`. Con `--quick` corre solo formato y análisis; con `--goldens`, solo los golden tests; con `--update-goldens`, solo los golden tests, que vuelven a escribir sus imágenes; con `--no-goldens`, todo menos ellos; con `--e2e`, solo el flujo de punta a punta, en Chrome o en el simulador o emulador que se le indique. CI ejecuta ese mismo archivo y nada más: completo y sin golden tests en Linux, en cada pull request y en cada cambio de `main`; con `--goldens` en macOS, en los pull requests que pueden cambiar una imagen; con `--e2e` en Linux, en Chrome y en un emulador de Android, en los que pueden cambiar la app, y en macOS, en un simulador de iOS, tras cada cambio de `main` y cada semana | AC-E3, AC-E10 | Los flujos de CI solo llaman a `tool/check.sh`. Sus modos tienen tests en `test/tool/check_test.dart` |
| G-P2 | Flutter queda fijado en 3.50.3 para el proyecto y para CI | 0007 | Archivo de versión del proyecto y configuración de CI |
| G-P3 | El código generado se versiona y nunca se edita a mano | 0007, AC-R1 | `tool/check.sh` lo regenera y falla si aparece alguna diferencia. Un hook impide editarlo (AC-H3) |
| G-P4 | Commits pequeños y en inglés. Título según Conventional Commits: `tipo(ámbito): descripción`, en imperativo y minúsculas, de 72 caracteres como máximo y sin punto final. Cuerpo: solo una lista con `*`, cada línea con un verbo en pasado (`Added`, `Fixed`, `Changed`, `Removed`, `Updated`, `Refactored`, `Migrated`, `Deprecated`) y los criterios que cubre entre paréntesis. Sin líneas de coautoría ni de atribución a herramientas | AC-E5, P-8, estándar de Jorge | `tool/check.sh` revisa cada mensaje antes de subir, y CI otra vez. La configuración del proyecto desactiva la línea de coautoría que añade el agente |
| G-P5 | No se versionan carpetas `.planning/` ni transcripciones de sesiones de IA. Lo que se publica sobre el uso de IA son notas curadas en `ai/notes.md` | Privacidad | `.gitignore` |
| G-P6 | Un error que un agente repite se convierte en una línea de `AGENTS.md`, en una regla de este archivo, en un hook o en un lint | Aprendizaje | Revisión al cerrar cada bloque de trabajo |
| G-P7 | `main` recibe cambios solo por pull request con CI en verde. Integra Jorge, o el agente cuando Jorge lo autoriza para este repositorio. Nadie sube directo a `main`. Se integran sin aplastar los commits, para conservar el historial de test y código | AC-E13 | Un control en el equipo de desarrollo impide al agente subir a `main` e integrar fuera de los repositorios autorizados. Revisión del historial |
| G-P8 | El tiempo no es motivo para quitar o rebajar un criterio. Si algo no se construye, la razón escrita es técnica o de alcance | Decisión de Jorge | Revisión de la sección "Fuera de alcance" |
| G-P9 | Toda decisión y todo cambio de rumbo queda escrito el mismo día: la decisión en `docs/decisions/` y el cambio, con su razón y quién lo decidió, en la [bitácora](../docs/journal.md) | Decisión de Jorge | Revisión al cerrar cada bloque de trabajo |
| G-P10 | Las ramas se llaman `tipo/descripcion_corta`: el mismo tipo del commit, y una descripción en `snake_case` de tres palabras como máximo | P-8, estándar de Jorge | `tool/check.sh` revisa el nombre de la rama actual |
| G-P11 | El commit que integra un pull request lleva como título el del pull request, en el mismo formato, seguido de su número | P-8 | Revisión del historial de `main` |
| G-P12 | Los archivos que ningún compilador lee se validan: los JSON y los YAML del repositorio se pueden leer y los scripts de `tool/` tienen sintaxis válida. En los flujos y en las acciones propias, cada acción va fijada a un commit y ningún script interpola una expresión. Cada flujo declara sus permisos al inicio, y ninguno usa `pull_request_target` ni `write-all` | [0007](../docs/decisions/0007-toolchain-and-testing.md) | `tool/check.sh` corre `tool/config_files.dart`. Sus tests están en `test/tool/config_files_test.dart` |

## Harness de IA

| ID | Regla | Origen | Cómo se comprueba |
|---|---|---|---|
| G-H1 | `AGENTS.md` no pasa de 80 líneas y no repite la especificación: la enlaza | [0008](../docs/decisions/0008-ai-harness.md) | Comprobación en `tool/check.sh` |
| G-H2 | Los hooks y las skills llaman a los scripts de `tool/`. Ninguna comprobación vive solo dentro de un hook | 0008 | Revisión de código |
| G-H3 | El proyecto no depende de un agente concreto: una persona puede hacer todo con los scripts de `tool/` y un agente distinto arranca con `AGENTS.md` | 0008 | El README lo documenta. CI no usa ningún agente para verificar |
