---
name: change-db-schema
description: Cambia el esquema de la base de datos local. Sube la versión, exporta el esquema con las herramientas de drift, decide qué pasa con lo guardado y deja su test de migración. Úsala siempre que cambie una tabla, una columna o un índice del paquete de datos.
---

# Cambiar el esquema de la base

Todo cambio en `packages/pokedex_data/lib/src/tables.dart`, o en la lista de tablas de `lib/src/database.dart`, es una versión nueva del esquema (G-D4). Lo guardado es una copia de PokéAPI: una migración puede vaciarlo, nunca dejar la app sin abrir (AC-O7). Los comandos de `drift_dev` corren dentro de `packages/pokedex_data`; los demás, desde la raíz.

1. **Escribe primero el test** de lo que el cambio permite, en `test/src/database_test.dart`, y súbelo solo en un commit `test(data):` que queda en rojo (G-T4). En ese mismo commit, si cambian las columnas de un detalle, actualiza la lista del test `AC-O9`: las nombra una por una para que una de más no pase sin que alguien la mire (G-D3).

2. **Cambia las tablas** en `lib/src/tables.dart` y **sube en uno** `schemaVersion` en `lib/src/database.dart`. Las dos cosas van juntas. Una columna nueva que la migración añade a filas que ya existen es opcional o lleva un valor por defecto (`withDefault`): SQLite no añade una columna obligatoria sin él, y el error solo aparece al migrar una base con filas. Una fecha se declara con `integer().map(const EpochMilliseconds())`, no con `dateTime()`, que guarda segundos enteros. Un conversor que usa una tabla se importa también en `database.dart`: lo necesita `database.g.dart`, que el análisis no mira, así que si falta lo dicen los tests al compilar y no `flutter analyze`.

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

5. **Decide qué pasa con lo guardado y escribe el paso.** `make-migrations` regeneró `stepByStep` con un argumento obligatorio para la versión nueva, `from<N-1>To<N>`: hasta que lo escribas, el análisis falla con `missing_required_argument`. Ningún camino es "sin código".

   `migration` en `lib/src/database.dart` corre la migración entera en una transacción, con la versión que escribe cada paso: una base de `_keptFrom` en adelante migra paso a paso y conserva lo guardado; una más antigua, o de una versión desconocida, se vacía con `_recreate`.

   - **Conservarlo**, que en este proyecto es la regla: el demo en vivo ya tiene bases de la versión 1, con las páginas, los detalles y las imágenes de sus visitantes. Escribe el paso de modo que pueda correr sobre una base que ya tiene lo que añade:

     ```dart
     from2To3: (migrator, schema) async {
       final columns = await customSelect(
         "SELECT name FROM pragma_table_info('pokemon_details')",
       ).map((column) => column.read<String>('name')).get();
       if (!columns.contains('base_experience')) {
         await migrator.addColumn(
           schema.pokemonDetails,
           schema.pokemonDetails.baseExperience,
         );
       }
     },
     ```

     Si la versión anterior no guardaba un dato que ahora se muestra, el paso marca vencido lo guardado, con su fecha al inicio del tiempo: se muestra al momento y se vuelve a pedir (AC-O6).
   - **Vaciarlo**, solo cuando lo guardado ya no sirve y Jorge lo decide, porque los visitantes pierden lo suyo: sube `_keptFrom` a la versión nueva y deja el paso vacío, con un comentario que diga que no corre nunca, porque toda base anterior se recrea:

     ```dart
     // Never runs: every database before _keptFrom is emptied.
     from2To3: (migrator, schema) async {},
     ```

     Vaciar rompe los tests que prometían conservar lo de las versiones anteriores, como los de `migration_from_v1_test.dart`, y con ellos la evidencia de los criterios que llevaban, como AC-O6 y AC-O7 del bloque 16. En el commit `test(data):` del cambio, reemplázalos por tests de que la base abre vacía, da a esos criterios otra evidencia en el bloque o cámbialos con `add-criterion`, y escribe en la decisión 0003 por qué se deja de conservar.

   **Cada paso es atómico o se puede repetir.** Atómico es lo normal: corre dentro de la transacción de `migration`, así que no escribas nada fuera de ella. Si un paso no puede ir en una transacción, tiene que poder correr dos veces sin fallar, porque una migración cortada se repite en la siguiente apertura; una columna que ya existe hace fallar `addColumn` en cada apertura y la base queda inservible.

   Los tests del paso van en un archivo propio del bloque, en `test/drift/pokedex/`, como `migration_from_v1_test.dart`:

   - Siempre, una base de la versión anterior con datos, guardados con `verifier.schemaAt(<N-1>)` y su `rawDatabase`, que se lee después de `migrateAndValidate` con todo lo que el camino promete.
   - Siempre, la misma base con el resultado del paso ya aplicado y la versión anterior todavía marcada, como la columna ya añadida, que abre como la versión nueva con sus datos. Es lo que prueba un paso de una sola sentencia, como un `addColumn` solo: SQLite la aplica entera o no la aplica, así que no hay mitad que cortar.
   - Si el paso tiene más de una sentencia, además la migración cortada a mitad, con un trigger que aborte su última sentencia, como el `UPDATE` que marca vencido: la base tiene que quedar como la dejó la versión anterior y migrar en la siguiente apertura.

   Para vaciar basta el test de abrir y leer vacío.

6. **Los tests de esquema ya cubren la versión nueva**, sin tocarlos. En `test/drift/pokedex/migration_test.dart`, `G-D4` falla si las tablas del código no son las del último esquema exportado o si la versión no coincide, y `AC-O7` abre una base de cada versión exportada, y una de versión desconocida, y exige el esquema nuevo.

7. **Actualiza la decisión**: si cambió qué se guarda, la tabla "Qué se guarda" de `docs/decisions/0003-cache-policy.md`.

8. **Verifica**: los tests del paquete pasan y `tool/check.sh` también. Después, el commit `feat(data):` con las tablas, la versión, el código generado, el esquema exportado y las bases de `generated/`. Si llegaste desde `add-api-model`, es el mismo commit que el del modelo: la base escribe la entidad, así que el paquete no compila con uno sin el otro.

La versión 1 se exportó sin versión anterior, y con un solo esquema `make-migrations` no genera las bases de `generated/`. Se generaron una vez con `dart run drift_dev schema generate --data-classes --companions drift_schemas/pokedex test/drift/pokedex/generated`. Desde la versión 2 las mantiene `make-migrations`.
