# 0001. Arquitectura: Clean ligera en paquetes

## Contexto

La prueba evalúa arquitectura y criterio técnico (E-3) y pregunta por qué lo elegido escala a un producto real (P-1). Deja la elección al candidato. Las entregas públicas anteriores de esta misma prueba usan un solo paquete con carpetas `data / domain / presentation`.

**Premisa de Jorge.** La app es pequeña, pero se construye con las prácticas de un proyecto grande, porque migrar después cuesta más. El criterio con que se aplica: se adopta desde el inicio lo que un proyecto grande necesita y es caro de introducir tarde. Lo que sería puro trámite a cualquier tamaño no se añade, y se dice por qué.

## Opciones

1. **Un paquete con carpetas por capa.** Lo más simple. Las capas se separan solo por convención: nada impide que una pantalla importe el cliente HTTP.
2. **Capas al estilo de Very Good Ventures.** Tres paquetes: cliente de la API, almacenamiento y repositorio, con los modelos dentro del repositorio. No tiene capa de dominio con ese nombre.
3. **Clean ligera.** Dominio, datos y sistema de diseño como paquetes, presentación en `lib/`, sin casos de uso que solo reenvíen.
4. **Clean completa por feature.** Paquetes de dominio, datos y presentación por cada feature, con casos de uso. Es lo que VGV reserva para repositorios con varias apps.

## Decisión

Opción 3, sobre un workspace de Dart: un solo `flutter pub get` y un solo archivo de versiones para todo.

```
packages/pokedex_domain/   entidades, fallos tipados y contratos: PokemonRepository,
                           monitor de conexión y reporte de errores. Dart puro
packages/pokedex_data/     cliente de PokéAPI con modelos generados, base de datos local,
                           mapeadores e implementación del repositorio. Sin Flutter
packages/app_ui/           tokens, tema claro y oscuro y componentes compartidos.
                           Solo Flutter y `material_ui`: no conoce el dominio
lib/app/                   arranque e inyección de dependencias, rutas tipadas, composición
                           de las features y lo que toca plugins de plataforma
lib/l10n/                  traducciones
lib/pokedex/               listado: cubit/ y view/
lib/pokemon_detail/        detalle: cubit/ y view/
lib/connection/            aviso de conexión: cubit/ y view/
integration_test/          prueba de punta a punta (bloque 14)
tool/                      verificación, trazabilidad y service worker
```

Reglas de dependencia, comprobadas por las reglas G-A1 a G-A7:

- Datos depende de dominio y nunca al revés.
- `lib/` conoce solo el dominio y `app_ui`, salvo `lib/app/`, que arma las implementaciones y las inyecta.
- Los plugins de plataforma viven únicamente en `lib/app/`, detrás de contratos del dominio.
- Las features no se importan entre sí: se componen en `lib/app/`. Así sacar una feature a su propio paquete es mover una carpeta.

El contrato del repositorio entrega los datos como streams que salen de la base de datos local ([0003](0003-cache-policy.md)).

## Qué se adopta por ser proyecto grande

| Práctica | Dónde se decide |
|---|---|
| Base de datos SQL con esquema versionado y migraciones probadas | [0003](0003-cache-policy.md) |
| Generación de código para modelos, base de datos y rutas | [0007](0007-toolchain-and-testing.md) |
| Sistema de diseño en su propio paquete, con tokens | Este documento, G-U4 |
| Rutas tipadas | [0006](0006-navigation-and-layout.md) |
| Cobertura mínima exigida, prueba de punta a punta y mutation testing | 0007 |
| Entrega continua y trabajo por pull requests | 0007 |
| Punto único de reporte de errores | AC-N5 |
| Harness de IA | [0008](0008-ai-harness.md) |
| Diseño antes del código, con todos los estados | [0009](0009-visual-design.md) |

## Qué no se añade, y por qué no es por tamaño

- **Casos de uso.** Con la lógica actual cada uno solo reenviaría la llamada al repositorio. En un proyecto grande tampoco se escribirían así: aparecen cuando una lógica se repite en dos Cubits o combina dos repositorios.
- **Un paquete por feature.** Las reglas de imports ya mantienen las features aisladas. El paquete propio se justifica cuando una segunda app las comparte.
- **Sabores y entornos.** Hay un solo entorno. El arranque recibe por parámetro el reporte de errores y la función que arma las dependencias, así que añadir otro entorno es sumar un punto de entrada que pase otras.
- **Un contenedor de inyección.** La inyección por constructor escala y es la que usa VGV.

## Qué sacrificamos

- Más archivos de configuración que un paquete único.
- La regla "las pantallas no importan datos" la impone un test y no el compilador, porque la app necesita el paquete de datos para armar las dependencias.
- Un paso de generación de código en el ciclo de trabajo.

## Qué nos haría cambiar

- La misma lógica repetida en dos o más Cubits: aparecen casos de uso en el dominio.
- Una segunda app o marca que comparta features: se pasa a la opción 4. Los paquetes actuales se mueven, no se reescriben.
- Un segundo entorno de servidor: sabores por plataforma.
