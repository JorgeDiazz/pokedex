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
| Cobertura | `very_good test`, con mínimo por paquete | Entiende el workspace y excluye lo generado (AC-E11) |

Dependencias previstas:

- **Dominio:** `equatable` y `meta`.
- **Datos:** `http`, `drift`, `json_annotation`.
- **Sistema de diseño:** Flutter y `material_ui`, el paquete donde vive Material desde Flutter 3.47. El import antiguo está obsoleto (G-U5).
- **App:** `material_ui`, `bloc` para los Cubits, `flutter_bloc` para las pantallas, `go_router`, `drift_flutter` y `connectivity_plus`. Las dos últimas son plugins y solo se usan en `lib/app/`.
- **Desarrollo:** `build_runner`, `json_serializable`, `drift_dev`, `go_router_builder`, `bloc_test`, `alchemist`, `integration_test`.

Por qué se mantiene `http` y no se pasa a un cliente con interceptores: el cliente de la API es una sola clase detrás de un contrato, así que cambiarlo no toca nada más. Es la única elección de esta tabla que resulta barata de migrar.

## Decisión: niveles de prueba

| Nivel | Qué asegura | Herramienta |
|---|---|---|
| Dominio y datos | Id desde la URL, mapeo del detalle con respuestas reales recortadas, política de vigencia, esquema y migración, tope de imágenes, fin de lista, 404 | `test`, con un cliente falso escrito a mano y SQLite real en memoria |
| Cubits | Carga inicial, bloqueo de doble paginación, revalidación que no bloquea, fallo de página que conserva ítems, reintento manual y automático, estados del detalle | `bloc_test` |
| Widgets | Cada estado muestra lo que debe, layout según el ancho, scroll que dispara la carga, relleno en pantalla ancha, navegación por URL, textos en dos idiomas | `flutter_test` |
| Accesibilidad | Tamaño de los elementos pulsables, etiquetas y contraste, en claro y en oscuro | Las guías de accesibilidad de `flutter_test` |
| Golden | Componentes de `app_ui` y todos los estados de cada pantalla en tres tamaños (390×844, 844×390 y 1280×800), en claro y en oscuro | `alchemist` |
| Arquitectura | Reglas G-A1 a G-A7, G-U1, G-U3 y G-U4 | Test que revisa imports y `pubspec.yaml` |
| Punta a punta | El flujo de AC-E10 contra una API falsa, en Chrome, en un simulador de iOS y en un emulador de Android | `integration_test`. En Chrome, con `flutter drive` y chromedriver |
| Calidad de los tests | Que detecten errores reales en datos y Cubits | `mutation_test` |
| Manual | Sin conexión en Chrome, Safari y Firefox, build de release en Android, giro del dispositivo, lector de pantalla | Lista de verificación en `docs/` |

El cliente de la API se sustituye por un doble escrito a mano, como recomienda la guía oficial de Flutter: obliga a que la interfaz sea clara. La base de datos no se sustituye: los tests usan SQLite real en memoria, así que prueban las consultas de verdad.

**Orden de trabajo.** En dominio, datos y Cubits, primero el test que falla y después el código, en el mismo commit (G-T4). Los tests de widgets se escriben en el mismo bloque que su pantalla, y los golden cuando la pantalla ya existe (G-T5). Cada test nombra el criterio que cubre (G-T2).

**Golden tests.** `alchemist` produce dos juegos:

- Los de CI reemplazan el texto por bloques, lo que elimina la mayor diferencia entre sistemas. Aun así las formas suavizadas y las imágenes pueden variar entre un Mac y un Linux, así que se generan y se comprueban solo en macOS, que es también el sistema de CI. Son los que se versionan.
- Los de plataforma, con texto real, se generan en local para revisar a ojo y no se versionan.

Una imagen agrupa todos los estados de una pantalla en un tamaño y un tema. Las imágenes de Pokémon se sustituyen por un relleno generado y las animaciones se congelan en un instante fijo. En el primer bloque se sube un golden trivial para confirmar que CI y el equipo local producen la misma imagen.

Quien corra `tool/check.sh` en Linux o Windows ejecuta todo menos los golden. El README lo dice.

**Cobertura.** CI exige 100 % en dominio y datos y 90 % en la app y el sistema de diseño, y ningún archivo por debajo de 80 % (G-T6). No cuentan el código generado, las traducciones generadas, las vistas previas ni los archivos que solo declaran tablas: `drift` no registra ejecución en esas declaraciones aunque las tablas se usen.

**Convenciones.** Los tests corren en orden aleatorio, reflejan la estructura de `lib/`, agrupan por clase y por método, usan dobles privados y buscan widgets por tipo. Los modelos de la API usan `json_serializable` con nombres en `snake_case`. La respuesta de detalle, de hasta 500 KB, se decodifica fuera del hilo de la interfaz. Los errores se registran con `dart:developer`, nunca con `print`. Estas reglas vienen de las convenciones de Flutter con las que trabaja Jorge y quedan escritas en `docs/conventions.md` ([0008](0008-ai-harness.md)).

## Decisión: integración y entrega

| Tema | Elección |
|---|---|
| Ramas | Una rama corta por bloque del [plan](../../specs/03-plan.md) y un pull request por rama. Se integran sin aplastar commits (G-P7) |
| Commits | Conventional Commits en inglés, sin coautoría, con los criterios en el cuerpo. `tool/check.sh` y CI comprueban el formato (G-P4) |
| CI | GitHub Actions. En macOS, un trabajo corre `tool/check.sh` y otro la prueba de punta a punta en Chrome y en un simulador de iOS. En Linux, un tercero la corre en un emulador de Android |
| Demo web | Firebase Hosting, proyecto `pokedex-87220`. Cada cambio en `main` se despliega; cada pull request publica una vista previa con su URL |
| Acceso de CI a Firebase | Sin llave guardada, con federación de identidad entre GitHub y Google, que es lo que recomienda la acción oficial. Si no se puede, una llave de cuenta de servicio como secreto |
| Android | Cada etiqueta `v*` compila un APK de release y lo adjunta a una release de GitHub. Va firmado con la llave de depuración: sirve para instalar y probar, no para una tienda |
| Dependencias | Dependabot para paquetes y acciones |
| Hooks de git | Ninguno propio. El equipo de desarrollo ya tiene uno a nivel de máquina y la barrera es CI |

## Por verificar durante la construcción

- Que `very_good test` aplique un mínimo distinto por paquete. Si no, un script propio sobre los reportes de cobertura.
- Que `mutation_test` entienda el workspace. La alternativa es `dart_mutant`, publicada en octubre de 2026.
- Que todas las dependencias resuelvan juntas. Es la primera tarea del andamiaje; hoy está comprobado para la base de datos, la generación de código y la serialización.
- Que la prueba de punta a punta corra estable en CI: con chromedriver, en el simulador de iOS y en un emulador de Android. El emulador va en Linux porque los equipos de macOS de GitHub no suelen poder arrancarlo; se confirma al montarlo.
- Que la organización de Google de la cuenta permita la federación de identidad.

## Qué sacrificamos

- Un paso de generación de código y más tiempo de CI.
- Los golden corren en el motor de pruebas, no en Chrome: lo que se ve en Web lo cubren la prueba de punta a punta y la lista manual.
- Los golden solo se comprueban en macOS.
- El APK no sirve para publicar en una tienda.

## Qué nos haría cambiar

- Colaboradores en Linux o Windows: generar los golden en un contenedor para que cualquiera pueda comprobarlos.
- Autenticación o reintentos comunes a muchas llamadas: un cliente HTTP con interceptores.
- Publicación en tiendas: firma propia y distribución por los canales de cada tienda.
