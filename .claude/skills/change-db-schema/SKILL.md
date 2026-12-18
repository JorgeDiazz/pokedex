---
name: change-db-schema
description: Cambia el esquema de la base de datos local. Sube la versión, exporta el esquema con las herramientas de drift, decide qué pasa con lo guardado y deja su test de migración. Úsala siempre que cambie una tabla, una columna o un índice del paquete de datos.
---

# Cambiar el esquema de la base

Todo cambio en `packages/pokedex_data/lib/src/tables.dart`, o en la lista de tablas de `lib/src/database.dart`, es una versión nueva del esquema (G-D4). Lo guardado es una copia de PokéAPI: una migración puede vaciarlo, nunca dejar la app sin abrir (AC-O7). Los comandos de `drift_dev` corren dentro de `packages/pokedex_data`; los demás, desde la raíz.

1. **Escribe primero el test** de lo que el cambio permite, en `test/src/database_test.dart`, y súbelo solo en un commit `test(data):` que queda en rojo (G-T4). En ese mismo commit, si cambian las columnas de un detalle, actualiza la lista del test `AC-O9`: las nombra una por una para que una de más no pase sin que alguien la mire (G-D3).

2. **Cambia las tablas** en `lib/src/tables.dart` y **sube en uno** `schemaVersion` en `lib/src/database.dart`. Las dos cosas van juntas. Una fecha se declara con `integer().map(const EpochMilliseconds())`, no con `dateTime()`, que guarda segundos enteros. Un conversor que usa una tabla se importa también en `database.dart`: lo necesita `database.g.dart`, que el análisis no mira, así que si falta lo dicen los tests al compilar y no `flutter analyze`.

3. **Regenera el código**:

   ```sh
   dart run build_runner build --workspace
   ```

4. **Exporta el esquema**:

   ```sh
   cd packages/pokedex_data && dart run drift_dev make-migrations
   ```

   Escribe `drift_schemas/pokedex/drift_schema_v<N>.json`, `lib/src/database.steps.dart` y las bases de cada versión en `test/drift/pokedex/generated/`. Todo se versiona y nada se edita a mano: `tool/editable.sh` lo impide. No toca `test/drift/pokedex/migration_test.dart`, que ya existe y es nuestro; si lo borras, el comando lo vuelve a crear con `flutter_test`, que este paquete no tiene.

   Si responde que el esquema de la versión actual "already exists and differs", cambiaste una tabla sin subir la versión: vuelve al paso 2. El archivo de una versión que ya está en `main` no se borra nunca. El de una versión que solo vive en tu rama sí se puede borrar y exportar otra vez.

5. **Decide qué pasa con lo guardado.**

   - **Vaciarlo**, que es lo normal y no pide código: `onUpgrade` ya borra todas las tablas y crea las nuevas ante cualquier versión que no sea la actual. Se pierde la caché y la app la vuelve a pedir.
   - **Conservarlo**, cuando volver a descargarlo cuesta, como las imágenes. Escribe el paso con `stepByStep`, de `database.steps.dart`, y deja el vaciado para las versiones desconocidas:

     ```dart
     onUpgrade: (migrator, from, to) async {
       if (from < 1 || from > to) {
         await _recreate(migrator);
       } else {
         await stepByStep(
           from1To2: (migrator, schema) async {
             await migrator.addColumn(
               schema.pokemonDetails,
               schema.pokemonDetails.baseExperience,
             );
           },
         )(migrator, from, to);
       }
     },
     ```

     `_recreate` es el cuerpo del `onUpgrade` de hoy, sacado a un método. La condición no sobra: ante una versión mayor que la actual, `stepByStep` no hace nada y deja la base con un esquema que el código no entiende. Añade en `migration_test.dart` un test que guarde una fila con la versión anterior, con `verifier.schemaAt(<N-1>)` y su `rawDatabase`, y la lea después de `migrateAndValidate`.

6. **Los tests de esquema ya cubren la versión nueva**, sin tocarlos. En `test/drift/pokedex/migration_test.dart`, `G-D4` falla si las tablas del código no son las del último esquema exportado o si la versión no coincide, y `AC-O7` abre una base de cada versión exportada, y una de versión desconocida, y exige el esquema nuevo.

7. **Actualiza la decisión**: si cambió qué se guarda, la tabla "Qué se guarda" de `docs/decisions/0003-cache-policy.md`.

8. **Verifica**: los tests del paquete pasan y `tool/check.sh` también. Después, el commit `feat(data):` con las tablas, la versión, el código generado, el esquema exportado y las bases de `generated/`.

La versión 1 se exportó sin versión anterior, y con un solo esquema `make-migrations` no genera las bases de `generated/`. Se generaron una vez con `dart run drift_dev schema generate --data-classes --companions drift_schemas/pokedex test/drift/pokedex/generated`. Desde la versión 2 las mantiene `make-migrations`.
