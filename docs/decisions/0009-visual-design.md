# 0009. Diseño visual: Cartel

## Contexto

La prueba evalúa calidad de interfaz y experiencia (E-1) en móvil y en Web. La primera versión de esta decisión eligió un aspecto sobrio, de obra de consulta: superficies neutras, líneas finas, sin sombras. Jorge la descartó al verla: la app debe llamar la atención desde el primer minuto, con animaciones y efectos, sin dejar de verse profesional.

Cómo se llegó a la nueva dirección:

1. **Siete agentes especialistas revisaron el lienzo en paralelo**, cada uno con una mirada: experiencia de uso, dirección de arte, movimiento, accesibilidad, viabilidad de efectos en Flutter, recursos de diseño e inspiración visual. Coincidieron en lo esencial: el arte debe mandar, abrir un detalle debe conservar la continuidad, el color debe ser un evento y cada estado de error necesita un motivo propio.
2. **Tres direcciones se construyeron como prototipos interactivos**, con datos e imágenes reales y movimiento, porque un tablero estático no muestra una animación.
3. **Jorge eligió usándolos.**

## Opciones

1. **Obra de consulta.** La versión anterior. Correcta y ordenada, pero sin impacto: el listado no tenía color y el arte quedaba en una placa pequeña.
2. **Cartel.** Un afiche por Pokémon: campo de color a sangre, números gigantes, tipografía de exhibición.
3. **Aurora.** Sala oscura donde cada Pokémon emite la luz de sus tipos. La más pulida, pero el brillo debe contenerse para que el texto sea legible, y su tema claro es más débil.
4. **Álbum.** Láminas con contorno y sombra dura que se colorean al abrirlas. Con personalidad, pero más juguetona de lo que conviene, y su rejilla complica el giro de pantalla y el texto grande.

## Decisión

Opción 2, Cartel, con dos piezas tomadas de las otras: el radar de estadísticas de Aurora, como vista alternativa, y de Álbum el vuelo de regreso y el contador de abiertos.

**El detalle es un afiche.**

- Un campo de color ocupa cerca de la mitad de la pantalla, con el degradado de los dos tipos del Pokémon, o un solo color si tiene uno.
- Detrás va su número, gigante y casi transparente, recortado por el borde.
- El arte oficial es grande y se sale del campo por abajo, apoyado en una sombra de contacto.
- El nombre va en tipografía de exhibición, en mayúsculas.
- Debajo: tipos, altura y peso en cifras grandes, habilidades y estadísticas con su total.

**El listado es neutro y se colorea al explorar.**

- Cada fila lleva primero el sprite, con los píxeles nítidos, después el número y el nombre.
- El listado no conoce los tipos (AC-L4), así que el color no puede estar ahí de entrada. Llega al abrir un detalle: desde entonces su fila queda marcada con el color de su tipo y una señal que no depende del color.
- El encabezado cuenta cuántos se han abierto. La marca dice además qué se puede abrir sin conexión.

**Las estadísticas van en barras**, con cada valor escrito y el total en grande. Un interruptor las cambia a un radar de seis ejes, relleno con el degradado de los tipos. Su escala no ocupa espacio fijo: un botón de información abre una explicación corta y, mientras está abierta, marca los valores sobre las propias líneas. La explicación se abre hacia arriba para no tapar el gráfico que explica. Casi ninguna Pokédex ofrece un radar. Queda como segunda vista porque las barras se leen mejor cuando los valores son muy bajos o muy desiguales.

**Cada estado tiene su motivo**, hecho con tipografía: el número tachado cuando no existe, guiones cuando falla, puntos cuando no hay conexión. El texto sigue diciendo qué pasó y qué hacer.

**En pantalla ancha**, sin selección, el panel derecho es una portada con el rango de números y los atajos de teclado. La fila seleccionada se invierte y lleva una barra lateral.

**Tipografías**, las dos con licencia abierta y empaquetadas en la app ([0004](0004-offline-on-web.md)): Big Shoulders Display para nombres y números, Recursive para el texto y las cifras monoespaciadas.

**Color.** Las superficies son neutras, en claro y en oscuro. El único color es el del tipo. Cada tipo tiene tres valores por tema: acento, campo y el color de texto que va encima, que cumple contraste de 4,5 a 1. Blanco o negro fijo no sirve: el blanco falla sobre cinco tipos claros y la tinta sobre dieciséis.

**Tamaños para el dedo.** Todo lo que se pulsa mide al menos 48 por 48 px y se ve de ese tamaño. En teléfono, un control con varias opciones, como el de barras y radar, ocupa todo el ancho y reparte ese ancho entre sus opciones. Ningún texto baja de 12 px.

**Profundidad sin efectos caros.** No hay desenfoque ni sombras difusas. La profundidad sale de superponer, de la escala y de una sombra de contacto.

**Se conserva de la versión anterior:** la escala de espaciado (4 a 48), los radios, los roles de color neutros, el corte de 840 px, las áreas táctiles de 48, el anillo de foco y los textos de cada estado.

El movimiento se decide aparte, en la [decisión 0010](0010-motion.md). Los tokens y la especificación de cada pantalla se exportan a `design/` y se implementan en `app_ui` ([0008](0008-ai-harness.md), G-U4).

## Qué no se toma de otras Pokédex

- La marca Pokémon, la Poké Ball en cualquier forma, el aspecto de consola roja y los íconos de tipo de los juegos.
- Los dos esquemas más repetidos: la rejilla de fichas rellenas de color y el encabezado de color con una hoja blanca de pestañas encima.

## Por verificar durante la construcción

- Nombres largos con el texto del sistema al 200 % (AC-R8): el nombre de exhibición debe reacomodarse, no desbordarse ni limitarse.
- Que los degradados no muestren bandas en pantallas de baja calidad.
- El radar en horizontal, donde hay solo 390 px de alto.

## Verificado

En `app_ui`, el 18 de diciembre de 2026, al construir el sistema de diseño:

- **Las dos familias se empaquetan como subconjunto.** Ocupan 141 KB en lugar de los 2,6 MB de los archivos completos: solo los pesos y los ejes que el diseño usa y los caracteres del español y del inglés. Dibujan lo mismo que los originales, y cómo se produjeron está en [`packages/app_ui/assets/fonts/README.md`](../../packages/app_ui/assets/fonts/README.md).
- **Un nombre largo se encoge a su ancho**, en la fila, en el afiche y en la barra, sin bajar de 12 px, ni de 11 en compacto: si a ese tamaño no cabe, pasa a otra línea; nunca se corta. Con el texto del sistema al 200 % ninguna vista previa de los componentes desborda, en ninguno de los dos temas, ni con la fuente de pruebas ni con las del diseño, y un test mide cada texto como se dibuja.
- **El radar recibe su ancho máximo de quien lo usa.** Junto al afiche lo da la altura del panel, y con poca altura no pasa de 176 px. La pantalla en horizontal se comprueba en su bloque.
- **La app se aparta del prototipo en ocho puntos**, cada uno por un criterio, una regla o una decisión de Jorge. Están en [`design/README.md`](../../design/README.md).

## Qué sacrificamos

- Un listado sin color al abrir la app por primera vez. Es consecuencia de no pedir el detalle de cada Pokémon.
- Dos familias tipográficas empaquetadas en lugar de una.
- Dos vistas de las mismas estadísticas que mantener y probar.

## Qué nos haría cambiar

- Una fuente de datos que entregue los tipos en el listado: las filas podrían nacer con color.
- Una marca con identidad propia: los roles neutros ya están separados de los colores de tipo, así que cambia el tema sin tocar las pantallas.
