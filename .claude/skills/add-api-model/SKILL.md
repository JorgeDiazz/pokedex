---
name: add-api-model
description: Añade un modelo de respuesta de PokéAPI al paquete de datos, o un campo a un modelo que ya existe, con su fixture real, sus tests, su código generado, su mapeador al dominio y su petición en el cliente. Úsala cuando la app necesita leer un endpoint nuevo, una respuesta que todavía no tiene modelo o un dato más de una que ya lo tiene.
---

# Añadir un modelo de la API, o un campo a uno que existe

Un modelo declara solo los campos que la app usa (G-D3): lo que no se declara se descarta al leer y nunca llega a la base (AC-O9). Todo vive en `packages/pokedex_data` y nada de esto se exporta en `lib/pokedex_data.dart`: fuera del paquete solo se ven las entidades del dominio. Los pasos sirven para un modelo nuevo y para un campo nuevo de un modelo que ya existe; donde cambian, lo dicen.

1. **Decide primero qué llega al dominio.** Lo que se lee de la API termina en una entidad de `pokedex_domain`. Una entidad nueva, o un campo nuevo en una que existe, es un cambio del contrato del dominio: se decide y se hace antes, con su test y sus commits, porque desde el paso 3 los tests de este paquete ya lo necesitan.

2. **Mira una respuesta real** antes de escribir nada. Nunca imágenes (G-U2).
   - Para un modelo nuevo, guarda una copia recortada como fixture, con un nombre que todavía no exista en `test/fixtures/`: los que hay los leen otros tests. Conserva los campos que vas a usar y unos pocos de los que no, para que el test pruebe que sobran.

     ```sh
     curl -s https://pokeapi.co/api/v2/<recurso>/<id> |
       jq '{id, name, <campo que no usas>}' \
       > packages/pokedex_data/test/fixtures/<recurso>_<id>.json
     ```

   - Para un campo nuevo, mira su valor real y comprueba que el fixture del modelo lo trae igual; si no, añádelo a mano. El del detalle es `test/fixtures/pokemon_1.json`.

     ```sh
     curl -s https://pokeapi.co/api/v2/pokemon/1 | jq '.<campo>'
     ```

3. **Escribe primero los tests** y súbelos solos en un commit `test(data):` que queda en rojo (G-T4). Si prefieres ir por partes, cada parte lleva su commit `test(data):` antes del código que lo hace pasar: un test que llega en verde no prueba nada.
   - El del modelo, en `test/src/models/<modelo>_test.dart`, leyendo el fixture con `File('test/fixtures/…')`: los tests de este paquete corren con el paquete como directorio de trabajo. Cubre lo que lee de la respuesta real, cada campo opcional cuando falta y un campo obligatorio ausente o de otro tipo, que lanza `CheckedFromJsonException`.
   - El del mapeador, en `test/src/mappers_test.dart` (paso 6).
   - El de la petición, en `test/src/poke_api_test.dart`, si la petición es nueva (paso 7).
   - Para un campo nuevo de un modelo que ya existe, además, las expectativas que comparan la entidad entera: `maps the fields that a real detail brings`, en `test/src/mappers_test.dart`, y el test `AC-D1` del grupo `over HTTP` de `test/src/cached_pokemon_repository_test.dart`, que guarda una respuesta real y la lee de la base. Sin este último todo queda en verde aunque la base no guarde el campo.

4. **Declara el modelo** en `lib/src/models/<modelo>.dart`, o el campo en el modelo que ya existe:

   ```dart
   import 'package:json_annotation/json_annotation.dart';

   part '<modelo>.g.dart';

   /// La respuesta de `GET /…`, con los campos en uso.
   @JsonSerializable()
   class PokemonResponse {
     /// …
     const new({required this.id, required this.sprites});

     /// …
     factory fromJson(Map<String, dynamic> json) =>
         _$PokemonResponseFromJson(json);

     /// …
     final int id;

     /// …
     final PokemonSprites sprites;
   }
   ```

   - La anotación va sin argumentos: `build.yaml` ya fija nombres en `snake_case`, modelos de solo lectura y lectura comprobada, que convierte cualquier campo ausente o de otro tipo en una sola excepción.
   - Un objeto anidado es otra clase anotada en el mismo archivo.
   - Un campo que puede venir en `null` pero tiene que estar lleva `@JsonKey(required: true)`: sin eso, que falte pasa por `null`.
   - Una clave que no es `snake_case` lleva su nombre: `@JsonKey(name: 'official-artwork')`.
   - Todo lo público lleva su `///`, en inglés.

5. **Genera el código**, desde la raíz. El `.g.dart` se versiona y no se edita: un hook lo impide (G-P3).

   ```sh
   dart run build_runner build --workspace
   ```

6. **Mapea al dominio** en `lib/src/mappers.dart`, con una extensión sobre el modelo. Su test, del paso 3, cubre cada campo y cada respuesta que rechaza. Lo que el dominio no puede representar lanza `const UnexpectedResponse()`. No uses `byName`, `!` ni `as`: lanzan errores que el cliente no clasifica. **Un campo que declaras en el modelo y que ningún mapeador lee pasa todas las comprobaciones**: se lee de la respuesta y no sirve para nada. Ningún test lo ve, así que repasa a mano que cada campo del modelo se use (G-D3).

7. **Añade la petición**, si es nueva, a `PokeApiClient`, en `lib/src/poke_api.dart`, con `_getJson(url, Modelo.fromJson)`: de ahí salen el límite de 10 segundos, la cancelación y la clasificación en los cinco fallos (AC-N1, AC-N2). Pasa `missingIsNotFound: true` solo si un 404 significa que el recurso no existe. Su test, del paso 3, comprueba la URL exacta con un `MockClient` y añade la petición al mapa `_jsonRequests` de `test/src/poke_api_test.dart`: con eso hereda los tests del tiempo máximo y de cada fallo. El doble `_FakePokeApi` de `test/src/cached_pokemon_repository_test.dart` implementa el cliente entero: el análisis te pide añadirle un método nuevo, y su `pokemon()` construye un `PokemonResponse`, así que un campo obligatorio nuevo de ese modelo, o de uno anidado como `PokemonAbilitySlot`, necesita ahí su argumento.

8. **Si el dato se guarda, sigue ahora la skill `change-db-schema`**, antes de verificar. La base lee y escribe la entidad en `lib/src/database.dart`: sin su columna el campo se pierde al guardarlo, y el test `AC-D1` del paso 3 sigue en rojo. Con un modelo nuevo, quien lo use desde el repositorio escribe la respuesta en la base antes de que nada la vea (G-D7).

9. **Verifica**: los tests del paquete pasan y `tool/check.sh` también. La cobertura del paquete es del 100 % y el código generado no cuenta. Si un test nuevo nombra un criterio, el paso de trazabilidad queda en rojo hasta el último commit de la rama, que es donde se regenera la matriz, una sola vez, con `dart run tool/traceability.dart`: los demás pasos corren igual. Después, el commit `feat(data):` con el modelo, su `.g.dart`, el mapeador y la petición; si el dato se guarda, en el mismo commit que el esquema del paso 8.
