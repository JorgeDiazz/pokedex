# Diseño

La referencia visual de la app: el prototipo interactivo que Jorge aprobó ([decisión 0009](../docs/decisions/0009-visual-design.md)) y los valores que se sacaron de él. Quien toque la interfaz lo lee antes, y lo que construya tiene que igualarlo en proporción, color, peso, espaciado y movimiento.

| Archivo | Qué es |
|---|---|
| [`prototype/`](prototype/) | El prototipo: `index.html`, `style.css` y `app.js`. Es desechable como código; manda como diseño |
| [`tokens.md`](tokens.md) | Sus valores, en tablas: color, tipografía, espaciado, tamaños y movimiento |

Los tokens viven en el código en `packages/app_ui/lib/src/tokens/`, y ahí es donde se cambian. `tokens.md` los explica; un test de `app_ui` falla si los colores de los tipos dejan de coincidir.

## Cómo abrirlo

```sh
python3 -m http.server 8000 --directory design/prototype
```

Y en el navegador, <http://localhost:8000>. Necesita conexión: pide los datos y las imágenes a PokéAPI y las fuentes a Google Fonts. La app, en cambio, lleva sus fuentes empaquetadas y el repositorio no contiene ninguna imagen de Pokémon (G-U2).

La barra oscura de abajo no es parte del diseño: son los controles del prototipo. Lo mismo se puede pedir por la URL:

| Parámetro | Qué hace |
|---|---|
| `?theme=light` o `?theme=dark` | Fija el tema |
| `?state=skeleton`, `error`, `empty`, `notfound` u `offline` | Fuerza un estado |
| `?stats=radar` | Abre las estadísticas en radar |
| `?info=1` | Abre la explicación de la escala del radar |
| `?rm=1` | Reduce el movimiento |

Un detalle se abre con `#/pokemon/6`. Para verlo como teléfono, 390 por 844; en horizontal, 844 por 390; en escritorio, 1280 por 800.

## Dónde la app se aparta del prototipo

Cada diferencia tiene su razón en un criterio, en una regla o en una decisión de Jorge. Lo demás tiene que coincidir.

| En el prototipo | En la app | Por qué |
|---|---|---|
| Los puntos del estado sin conexión parpadean cinco veces, 4,5 segundos | Se encienden una vez, uno tras otro, en 900 ms | Ninguna secuencia dura más de 900 ms ni se repite (AC-M4) |
| Los valores de los anillos del radar miden unos 8 px | Miden 12 px, y 11 en el modo compacto | Ningún texto baja de 12 px (AC-R8) |
| El título de la lista pasa de peso 500 a 800 al arrancar | Solo aparece | La fuente empaquetada lleva los pesos 800 y 900 |
| Las filas del primer pantallazo suben y aparecen | Suben, sin animar la opacidad | Ninguna fila anima su opacidad (G-U6) |
| Un botón sin acción se ve igual que uno activo | Se ve más pálido | El prototipo no tiene botones desactivados |
| El botón de información es una marca redonda de 26 px con contorno de tinta sobre un área táctil invisible de 48, y el botón de ícono es solo el ícono | Los dos son un círculo de 48 px que se ve: un fondo neutro con un filete fino, y el signo en el centro, del mismo tamaño | Decisión de Jorge sobre AC-R8: lo que se pulsa se ve de 48 por 48, sin un área invisible alrededor |
| El triángulo de "supera 150" es un carácter | Es un dibujo, como el vértice que marca | No depende de que la fuente lo tenga |
| Entre barras hay 60 ms | Hay 40 ms | Es el valor de la [decisión 0010](../docs/decisions/0010-motion.md) |
| Un sprite que llega crece y aparece | Solo crece | Ninguna fila anima su opacidad (G-U6) |
| Actualizar vacía la lista y muestra el esqueleto | La lista se queda mientras la regla barre, y vuelve al inicio cuando llega la primera página. Si falla, una nota bajo el título dice por qué | Lo guardado sigue a la vista mientras se actualiza (AC-L14) |
| No hay gesto de deslizar para actualizar | En móvil lo hay, sin indicador redondo: la regla bajo el título barre, como con el botón | Lo pide AC-L14. Un indicador redondo no pertenece al diseño |
| Con el puntero, el arte y el número gigante se desplazan un poco | No se mueven con el puntero; el número sí acompaña al desplazamiento | Pide un parámetro del afiche que no existe todavía |
| En horizontal compacto, el arte cuelga sobre el inicio de los datos | En un teléfono ancho, los datos empiezan pasado el arte | El arte tapaba las primeras letras de los datos y, al 200 %, el botón del radar (AC-R8) |
| En horizontal compacto, el total del radar va en la esquina | Va bajo el radar, como en las demás vistas | El componente del total es uno solo |
| Sin conexión, la silueta del sprite aparece también al llegar por un enlace directo | Solo aparece cuando la fila o el detalle guardado dan la dirección del sprite | La dirección la arma la capa de datos a partir del id, y la pantalla no la conoce de otro modo (AC-L4) |
| En teléfono, el detalle entra con un fundido de 150 ms | Entra con la transición de la plataforma, y con el fundido solo bajo movimiento reducido | La transición nativa y su gesto de volver ([decisión 0006](../docs/decisions/0006-navigation-and-layout.md)) |
| En dos paneles, la copia del sprite llega con el resorte de asentarse, en 500 ms | Llega en 400 ms con la curva de entrada | Es el token de énfasis del vuelo ([decisión 0010](../docs/decisions/0010-motion.md)) |
| Esc devuelve el foco a la fila también si el detalle se abrió con el puntero | Lo devuelve a la fila desde la que el teclado lo abrió | Con el puntero no hay foco que devolver: el foco se queda donde estaba |
