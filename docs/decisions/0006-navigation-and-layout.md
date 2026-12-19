# 0006. Navegación por URL y layout de dos paneles

## Contexto

La prueba pide al menos dos layouts por ancho (B-5.1), soporte horizontal (B-5.2) y pregunta por navegación e interacción de escritorio en Web (P-5).

## Opciones de navegación

1. **Navigator imperativo.** Sin URL por pantalla: en Web no funcionan los enlaces directos ni recargar.
2. **`go_router` con rutas tipadas generadas.** Es lo que recomienda VGV. Necesita generación de código.
3. **`go_router` con rutas declaradas a mano.** Rutas y parámetros como constantes.

## Decisión

Opción 2, con `go_router_builder`. El proyecto ya genera código ([0007](0007-toolchain-and-testing.md)), y con rutas tipadas un parámetro mal escrito no compila.

- Dos rutas hermanas: `/` y `/pokemon/:id`. **Las dos construyen la misma página, con la misma clave**; lo único que cambia es el id seleccionado. Si el detalle fuera una ruta hija, el navegador de la app apilaría siempre una pantalla sobre el listado y los dos paneles no serían posibles.
- Las features no conocen las rutas: avisan la selección con una función y `lib/app/` navega (G-A7).
- **La URL es la única fuente de verdad de qué Pokémon está seleccionado.** No se duplica en un Cubit. Es la única excepción a que el estado viva en Cubits (AC-S1).
- Se navega pasando solo el id, nunca el objeto. Así recargar o abrir un enlace directo funciona (AC-D4).
- Elegir un Pokémon cambia la URL con `go`, que en Web agrega una entrada al historial del navegador.
- URLs sin `#`.

**Botón atrás** (AC-D5). En el navegador, atrás y adelante recorren los Pokémon visitados. En Android no hay adelante: atrás desde un detalle vuelve al listado y, con dos paneles, quita la selección. En los dos casos, atrás navega a `/`.

**Layout.** Un solo corte, en 840 px de ancho (supuesto A#5):

| Ancho | Listado | Detalle |
|---|---|---|
| Menos de 840 px | Pantalla completa, una sola columna de filas | Pantalla aparte sobre el listado, dentro de un navegador interno de la página: conserva la transición nativa y el gesto de volver |
| 840 px o más | Panel izquierdo de ancho fijo | Panel derecho. Sin selección, invita a elegir |

Cruzar el corte, al girar el dispositivo o cambiar el tamaño de la ventana, conserva los ítems cargados y la selección, y deja a la vista el mismo primer ítem (AC-R4). Para eso el listado se mantiene montado en ambos layouts. Como el encabezado y la altura de las filas cambian con el ancho y la densidad, la posición de scroll no sirve tal cual: todos los ítems tienen el mismo alto, calculado con la escala de texto del sistema para que no se desborden al 200 % (AC-R8), así que al cambiar el layout se calcula dónde queda el primer ítem visible y se salta ahí.

**Escritorio y Web.** Foco visible y recorrido con Tab y Enter (AC-R5). Respuesta al puntero y barra de desplazamiento visible (AC-R6). Botón de actualizar, que en móvil es deslizar hacia abajo (AC-L14). El título de la pestaña sigue a la pantalla (AC-R7).

## Verificado

En un proyecto desechable, el 17 de diciembre de 2026, y desde el andamiaje en `test/app/routes_test.dart`:

- `go_router` con rutas tipadas acepta dos rutas hermanas que construyen una página con la misma clave. Ir de `/` a `/pokemon/:id`, o de un id a otro, actualiza la página en su sitio y conserva su estado, incluida la posición del scroll. Con la clave por defecto de cada ruta el estado se pierde. La ruta contenedora no hace falta.
- Atrás navega a `/` en los dos layouts: el botón de la barra y el gesto pasan por el navegador interno de la página, y el atrás del sistema por un `PopScope` en la raíz. Probado con tests de widgets, sin dispositivo.

Dos hallazgos que resuelve el bloque de navegación:

- Un id que no es un número, como `/pokemon/abc`, cae en la página de error que trae `go_router`. La app necesita la suya.
- Al cruzar el corte de 840 px la página conserva su estado, pero el listado pierde la posición del scroll si su subárbol no lleva una clave global.

En el bloque de navegación, el 19 de diciembre de 2026, con tests de widgets y en Chrome sobre un build de release servido por el emulador de Hosting, antes y después de su revisión:

- **El listado y el detalle llevan cada uno una clave global** y pasan de un layout al otro sin perder estado: los ítems, el scroll, la selección y lo que el detalle ya cargó. Cada selección es un detalle nuevo, con su propia clave.
- **Ancho**: el listado ocupa el 30 % del ancho, entre 320 y 400 px, y el panel derecho se funde entre la portada y cada detalle. **Estrecho**: un navegador interno con dos páginas. El botón atrás, el gesto, el atrás del sistema y Esc navegan a `/`.
- **El ancla del primer ítem** se toma en cada desplazamiento: qué fila está arriba y cuánto de ella se ve. Cuando cambian las medidas del listado, por el ancho, por girar o al volver de debajo de un detalle, salta a ella. El salto llega un cuadro después del cambio. Con el mismo alto de fila y de encabezado a los dos lados del corte, cruzarlo no movía el scroll ni sin ancla; girar el teléfono sí, porque cambia la densidad.
- **Una dirección que no es ruta**, como `/pokemon/abc`, muestra el estado de un Pokémon que no existe con el botón al listado, en lugar de la página de error de `go_router`.
- **El listado es una sola columna**, no una rejilla: ningún criterio pide columnas (AC-R2 a AC-R7 piden pantalla completa, dos paneles y conservar el primer ítem), y la fila del diseño, con el sprite que sobresale y el lomo de color, es una tira a lo ancho, como en el prototipo.
- **Desde el 150 % de texto del sistema hay un solo panel** (`AppBreakpoints.largeText`, AC-R8): es la forma más simple de que el nombre siempre quepa.
- **Teclado.** Las flechas mueven el foco entre filas también en Web, donde por defecto desplazan. Esc funciona aunque nada tenga el foco. Enter lleva el foco al nombre del Pokémon, en los dos layouts y con el anillo de foco: es el encabezado del detalle, lo primero que un lector de pantalla debe decir. En una columna el botón de volver queda antes en el orden de Tab, pero no recibe el foco al abrir. Si el detalle muestra un estado en lugar del afiche, el foco va a su primer control, también cuando el estado llega después y se lleva el nombre que tenía el foco; el afiche que vuelve tras reintentar lo devuelve al nombre. Esc lo devuelve a la fila.
- **Con dos paneles, cada panel tiene su propio orden de Tab.** En el orden de toda la pantalla, las filas y los controles del detalle se alternaban según su altura.
- **La barra de desplazamiento del listado**, donde hay puntero, se ve siempre y vive en una franja propia a su lado, de 12 px: encima de las filas tapaba el borde del botón de actualizar.
- **La portada previsualiza** la fila bajo el puntero o con el foco: su número, su nombre y su sprite. La vista del listado avisa esa fila con una función, como avisa la selección.
- **Un detalle abierto con el puntero junto al listado se anuncia** una vez, con cortesía, a los lectores de pantalla: en pantalla no se mueve nada y el foco se queda en la fila (AC-R10).
- **Una dirección que no es ruta muestra lo que se pidió**, `#abc`, y un id negativo, `#-1`, sin rellenar con ceros.
- **El título de la pestaña** es "Pokédex" en `/` y el nombre del Pokémon en su detalle, desde que se conoce: de la fila, del listado o del detalle cuando llega.

## Qué sacrificamos

- Las rutas dependen de código generado.
- Ítems de alto fijo: un nombre muy largo se recorta en lugar de ocupar otra línea.
- Un solo corte: una tablet vertical de 600 a 839 px usa el layout de una columna de navegación, con filas más anchas.

## Qué nos haría cambiar

- Un diseño que pida un tercer tamaño: un segundo corte en 600 px.
- Navegación con pestañas o flujos anidados: rutas con contenedor compartido.
