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
| Menos de 840 px | Pantalla completa, rejilla que agrega columnas según el ancho | Pantalla aparte sobre el listado, dentro de un navegador interno de la página: conserva la transición nativa y el gesto de volver |
| 840 px o más | Panel izquierdo de ancho fijo | Panel derecho. Sin selección, invita a elegir |

Cruzar el corte, al girar el dispositivo o cambiar el tamaño de la ventana, conserva los ítems cargados y la selección, y deja a la vista el mismo primer ítem (AC-R4). Para eso el listado se mantiene montado en ambos layouts. Como el número de columnas cambia, la posición de scroll no sirve tal cual: todos los ítems tienen el mismo alto, calculado con la escala de texto del sistema para que no se desborden al 200 % (AC-R8), así que al cambiar el layout se calcula dónde queda el primer ítem visible y se salta ahí.

**Escritorio y Web.** Foco visible y recorrido con Tab y Enter (AC-R5). Respuesta al puntero y barra de desplazamiento visible (AC-R6). Botón de actualizar, que en móvil es deslizar hacia abajo (AC-L14). El título de la pestaña sigue a la pantalla (AC-R7).

## Verificado

En un proyecto desechable, el 17 de diciembre de 2026, y desde el andamiaje en `test/app/routes_test.dart`:

- `go_router` con rutas tipadas acepta dos rutas hermanas que construyen una página con la misma clave. Ir de `/` a `/pokemon/:id`, o de un id a otro, actualiza la página en su sitio y conserva su estado, incluida la posición del scroll. Con la clave por defecto de cada ruta el estado se pierde. La ruta contenedora no hace falta.
- Atrás navega a `/` en los dos layouts: el botón de la barra y el gesto pasan por el navegador interno de la página, y el atrás del sistema por un `PopScope` en la raíz. Probado con tests de widgets, sin dispositivo.

Dos hallazgos que resuelve el bloque de navegación:

- Un id que no es un número, como `/pokemon/abc`, cae en la página de error que trae `go_router`. La app necesita la suya.
- Al cruzar el corte de 840 px la página conserva su estado, pero el listado pierde la posición del scroll si su subárbol no lleva una clave global.

## Qué sacrificamos

- Las rutas dependen de código generado.
- Ítems de alto fijo: un nombre muy largo se recorta en lugar de ocupar otra línea.
- Un solo corte: una tablet vertical de 600 a 839 px usa el layout de una columna de navegación, con más columnas en la rejilla.

## Qué nos haría cambiar

- Un diseño que pida un tercer tamaño: un segundo corte en 600 px.
- Navegación con pestañas o flujos anidados: rutas con contenedor compartido.
