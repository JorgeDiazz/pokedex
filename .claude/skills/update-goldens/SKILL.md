---
name: update-goldens
description: Actualiza las imágenes golden de la app o de app_ui después de un cambio que cambia cómo se ve algo, o fija las de una pantalla o un estado nuevo. Decide si la diferencia es la buscada, regenera las dos variantes en macOS, mira cada imagen y las sube con el cambio. Úsala cuando `tool/check.sh --goldens` falla o cuando una pantalla, un estado o un componente nace o cambia de aspecto.
---

# Actualizar los golden

Una imagen golden fija cómo se ve algo: una diferencia es un cambio buscado o un error, nunca ruido. Hay dos juegos (G-T3, [0007](../../../docs/decisions/0007-toolchain-and-testing.md)): el de CI, en `goldens/ci/`, dibuja el texto como bloques con la fuente de pruebas y es el único que se versiona; el de plataforma, en `goldens/macos/`, lleva las fuentes del diseño, solo se escribe al actualizar y Git lo ignora. Los dos se generan y se comparan solo en macOS. Las imágenes no se editan a mano: `tool/editable.sh` lo impide.

Dónde viven:

| Qué | Tests | Imágenes |
|---|---|---|
| Componentes de `app_ui`, desde sus vistas previas | `packages/app_ui/test/src/previews/gallery_golden_test.dart` y su par `gallery_platform_golden_test.dart`; el botón trivial en `test/src/theme/` | `packages/app_ui/test/src/*/goldens/` |
| El listado | `test/pokedex/view/pokedex_view_golden_test.dart` y `pokedex_view_platform_golden_test.dart` | `test/pokedex/view/goldens/` |
| El detalle | `test/pokemon_detail/view/pokemon_detail_view_golden_test.dart` y su par | `test/pokemon_detail/view/goldens/` |
| La página, la portada y la dirección que no es ruta | `test/app/view/pokedex_page_golden_test.dart` y su par | `test/app/view/goldens/` |

Las pantallas se dibujan desde sus vistas previas con `test/helpers/screen_goldens.dart`: una hoja por pantalla, tamaño y tema, con un escenario por estado. Los tres tamaños son los de `screens` en `test/helpers/screen_checks.dart`: 390×844, un teléfono, por debajo del corte de 840 y con una columna; 844×390, el mismo de lado, por encima del corte, con dos paneles y por debajo de 500 de alto, en tamaños compactos; y 1280×800, una ventana ancha con dos paneles normales. Cada uno cae en un lado distinto de `AppBreakpoints`.

1. **Mira qué falla**, en macOS:

   ```sh
   tool/check.sh --goldens
   ```

   Corre solo los golden, los de la app y los de `app_ui`, y al final nombra cada paquete que falló: un cambio en `app_ui` casi siempre cambia también las pantallas. Por cada imagen distinta, `flutter test` deja en la carpeta `failures/` del test cuatro imágenes: la versionada, la nueva, la diferencia aislada y la diferencia sobre la imagen, que marca dónde cambió. La carpeta no se versiona.

2. **Decide si la diferencia es la buscada.** Ábrelas. Si cambió lo que el cambio quería cambiar, y nada más, sigue. Un token de `app_ui`, como un color, lo fija además un test contra la referencia del diseño, `design/tokens.md` en el caso de los colores neutros: cámbiala también, o el paso 9 lo encuentra en rojo. Si cambió otra cosa, es un error: no se actualiza la imagen para taparlo. Se escribe primero un test normal que falle por esa razón, en su commit `test:`, y después el `fix:` (G-T4). Así nacieron, en el bloque de golden, la comprobación de palabras partidas de `checkScreen` y el arreglo del interruptor de las estadísticas.

3. **Si es una pantalla o un estado nuevo**, dale su escenario antes de generar:
   - Un estado nuevo de una pantalla que ya tiene golden entra solo: las hojas recorren `pokedexViewStates`, `pokemonDetailViewStates` y la lista de escenarios de la página. Basta con su vista previa (AC-E7). Sus Pokémon salen de `package:pokedex_domain/previews.dart`, el mismo para todas, para que un Pokémon no tenga datos distintos en dos hojas.
   - Cada escenario tiene que mostrar lo que hace a su estado, en los tres tamaños. Si eso queda bajo el pliegue, como el pie del listado o las estadísticas del detalle en un teléfono, el `pumpBeforeTest` del test lo trae a la vista: `_showFoot` desplaza el listado hasta su final y `_showStats` centra las estadísticas. Lo que se ve sin desplazar, como la cabecera del detalle, se queda en un escenario propio.
   - Un estado que necesita una interacción, como abrir una explicación o pasar el puntero, se hace en el `pumpBeforeTest` del test, sobre su escenario: `goldenScreen('<nombre>')`. Después de algo que carga una imagen, vuelve a llamar a `settleScreens`. Tras un toque, `pump()` y luego `pump(AppMotion.longest)`: el primer fotograma solo arranca la animación.
   - Una pantalla nueva lleva su par de archivos en su carpeta `view/`, como los de la tabla: el de CI declara `goldenTest` con una descripción que empieza por `AC-E4`, y el de plataforma solo lo llama con `GoldenVariant.platform`. La trazabilidad cuenta solo los `goldenTest` de esas carpetas.

4. **Regenera las dos variantes**, en macOS:

   ```sh
   tool/check.sh --update-goldens
   ```

   Vuelve a escribir las imágenes de todos los paquetes de Flutter: la variante de CI en `goldens/ci/` y la de plataforma en `goldens/macos/`. Es el comando de todos, personas y agentes, y no hace falta escribir `flutter test` en la terminal.

5. **Mira cada imagen que cambió**, en claro y en oscuro: primero la de plataforma, que se lee, y después la de CI, que es la que se sube.

   ```sh
   git status --short -- '*goldens/ci/*'
   ```

   Nada cortado, nada que se salga, ningún escenario en blanco, ninguna palabra partida, lo que define cada estado a la vista y los sprites en su sitio. En la variante de CI el texto se dibuja con una fuente de prueba hecha de bloques, así que no se lee: que diga lo correcto lo comprueban los tests de widgets, que buscan cada texto por su clave de traducción. Aun así, un cambio de texto suele cambiar también la imagen de CI, porque cada letra tiene su propia forma de bloque. Además, un texto de contorno, como los números grandes de la portada y de los estados, sale como un bloque negro también en oscuro: es como `alchemist` dibuja ese texto, no un error. Si una imagen muestra un error, vuelve al paso 2.

6. **Compara otra vez sin actualizar**: `tool/check.sh --goldens` en verde. Una imagen que cambia de una corrida a otra no fija nada: los sprites de las vistas previas llegan por el reloj real y `settleScreens` los espera; si algo nuevo carga imágenes de otra forma, haz que las espere también.

7. **Si fijaste algo nuevo, míralo fallar**: rompe a propósito lo que fija, como un color de `app_ui/lib/src/tokens/`, corre el paso 1 y comprueba que se pone en rojo. Deshaz la rotura.

8. **El commit.** Las imágenes van en el mismo commit que el cambio que las cambia: son su evidencia. Las de algo que ya existía y no tenía golden van en un commit propio cuya descripción empieza por `pin`, como `test(pokedex): pin every state of the list in golden images`. Sube solo `goldens/ci/`: `goldens/macos/` y `failures/` los ignora Git. Mira el tamaño de lo que añades (`ls -l <carpeta>/goldens/ci`): las 18 hojas de las pantallas pesan unos 2,3 MB.

9. **Verifica** con `tool/check.sh` completo. En CI los golden corren en macOS, en el flujo `goldens.yml`, en los pull requests que tocan la app, `app_ui`, los tests o lo que decide cómo corren; la comprobación de Linux los deja fuera.
