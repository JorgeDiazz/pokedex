# 0010. Movimiento

## Contexto

Jorge pidió una app que llame la atención desde el primer minuto, con animaciones y efectos, y que se vea profesional ([0009](0009-visual-design.md)). La app debe correr fluida en Android de gama baja y en Web, y respetar a quien pide menos movimiento.

Un agente diseñó el lenguaje de movimiento y otro comprobó qué es viable. Los dos trabajaron contra el código fuente de Flutter 3.50.3 y de `material_ui` 1.14, no de memoria.

## Opciones

1. **Sin movimiento propio**, solo las transiciones que trae Material. No cumple lo pedido.
2. **Un paquete de animación** (`flutter_animate`, `rive`, `lottie`). Rápido de escribir, pero el primero lleva dos años sin publicar y los otros dos necesitan archivos dibujados aparte.
3. **Movimiento propio con lo que trae el framework**, bajo reglas escritas.

## Decisión

Opción 3. **No hace falta ningún paquete de animación**: todo sale del framework y de `material_ui`, que ya incluye los resortes de Material 3 Expressive.

### Principios

1. **El movimiento explica.** De dónde vino algo, qué acaba de cambiar, qué me responde. Lo demás sobra.
2. **El color es el evento.** El color de tipo llega una vez, en el detalle. Un solo espectáculo por pantalla.
3. **El movimiento termina.** Nada se repite, salvo los indicadores de carga. Ninguna secuencia pasa de 900 ms.
4. **Nunca bloquea.** La navegación responde al soltar el dedo y toda animación se puede interrumpir.

### Tokens

Viven en `app_ui`, como el resto de valores visuales (G-U4). Ninguna pantalla escribe una duración o una curva suelta (G-U7).

| Token | Valor | Uso |
|---|---|---|
| rápido | 100 ms | Puntero encima, pulsación |
| ágil | 150 ms | Salidas y fundidos |
| base | 250 ms | Entradas pequeñas |
| énfasis | 400 ms | Vuelo, inundación de color, cambio de panel |
| lento | 600 ms | Estadísticas |
| pulso | 900 ms | Esqueleto de carga |
| escalonado | 30 ms entre filas, hasta 8; 60 ms entre bloques del detalle; 40 ms entre estadísticas | |

Las curvas y los resortes son los de `material_ui`, con nombre propio en `app_ui`.

### Momentos

| Momento | Qué pasa | Cómo se construye |
|---|---|---|
| Arranque | El título aparece y una línea se dibuja bajo el encabezado. La pantalla de arranque nativa usa el mismo color de fondo | Un controlador con intervalos |
| Esqueleto a contenido | El esqueleto se desvanece y las filas suben 12 px y aparecen, escalonadas. Solo el primer pantallazo | `AnimatedSwitcher` e intervalos |
| Paginación | Las filas nuevas aparecen; las que ya estaban no se mueven | Índice de la primera fila nueva |
| Llega un sprite | Crece y aparece al decodificarse | `Image.frameBuilder` |
| Pulsar una fila | El contenido se encoge un 2 % y vuelve con resorte | `Transform.scale` |
| Abrir un detalle, una columna | El sprite vuela de la fila al lugar del arte. Al volver, vuela de regreso | `Hero`, con su propio `HeroControllerScope` porque el navegador es interno ([0006](0006-navigation-and-layout.md)) |
| Abrir un detalle, dos paneles | No hay pantalla nueva: una copia del sprite cruza hasta el arte y el panel se funde | Capa superpuesta con un rectángulo interpolado, y `AnimatedSwitcher` |
| Llega el color | Al cargar el detalle, el campo de color se inunda en círculo desde el punto tocado. El arte oficial aparece sobre el sprite y se asienta con resorte | Un pintor propio que recorta un círculo |
| Estadísticas | Las barras se llenan con resorte, una tras otra, mientras los números cuentan hasta su valor. En la vista de radar, la figura crece desde el centro, vértice por vértice | `TweenAnimationBuilder`, y un pintor propio para el radar |
| Aviso de conexión | Entra empujando el listado y sale encogiéndose | `SizeTransition` |
| Estados de error | El motivo y el texto entran escalonados. Un reintento que vuelve a fallar sacude el bloque | Intervalos y una secuencia corta |
| Puntero y foco en Web | La fila cambia de tono y el sprite crece un poco. El anillo de foco aparece al instante, sin animarse | Estados de `InkWell` |
| Cambio de tema | Todos los colores se interpolan, también los de tipo | Tokens como extensión del tema |
| Respuesta háptica | Al tocar una fila, al armar el gesto de actualizar y cuando un reintento falla. Solo en móvil | `HapticFeedback` |

### Movimiento reducido

Una sola función en `app_ui` decide si el movimiento va reducido (G-U8). Lee dos banderas, porque cada sistema usa una distinta: Android la de "quitar animaciones", iOS la de "reducir movimiento" y Web las dos.

Con movimiento reducido cada momento se reemplaza por un fundido de 150 ms o aparece ya en reposo. No hay vuelo, inundación, escalonado ni resortes. Los indicadores de carga siguen, porque informan.

Flutter acorta solo las animaciones simples cuando Android pide quitarlas. Las repetidas y las de resorte no cambian, y la bandera de iOS no cambia nada por sí sola: por eso cada momento se ramifica a mano.

### Lo que no se usa, y por qué

| Efecto | Razón |
|---|---|
| Desenfoque y vidrio | Es lo más caro en Android de gama baja y en Web |
| Opacidad, máscaras o recortes animados por fila | Cada uno crea una capa aparte al pintar (G-U6) |
| Color ambiente sacado de la imagen | Analizar la imagen tarda hasta 76 ms; el color del tipo ya se conoce y tarda 1,5 ms |
| Sombreadores | Están disponibles en todas las plataformas, pero ningún momento los necesita |
| Animaciones que no terminan | Gastan batería y hacen imposible esperar a que la pantalla se asiente en un test |

### Pruebas

- Los golden y los tests de widgets corren con las animaciones apagadas, así cada pantalla se captura en reposo (G-T8).
- Cada momento tiene un test con movimiento reducido, y uno comprueba que no queda ningún cuadro pendiente al terminar.
- Presupuesto de rendimiento (AC-M6): construir y pintar en 8 ms o menos en el percentil 90, sin cuadros perdidos durante el vuelo. Se mide en modo profile, en un Android de gama baja y en Chrome.

## Por verificar durante la construcción

- El presupuesto de rendimiento en un Android de gama baja físico. En Chrome ya se midió; el emulador no sirve para medir el pintado (ver "Verificado").
- El vuelo del sprite durante el gesto de volver de Android y de iOS.
- Que el radar animado no cree capas costosas.

## Verificado

En `app_ui`, el 18 de diciembre de 2026, al construir el sistema de diseño:

- **Cada componente tiene sus dos caminos.** Con movimiento completo, cada vista previa queda en reposo a los 900 ms, salvo las que llevan un indicador de carga. Con movimiento reducido, cada una está en reposo desde el primer cuadro o tras un fundido de 150 ms.
- **Los puntos del estado sin conexión se encienden una sola vez.** En el prototipo parpadeaban cinco veces, 4,5 segundos, que es más de lo que permite el tercer principio.
- **El título de la lista no cambia de peso al arrancar.** La fuente empaquetada lleva solo los pesos 800 y 900: el título aparece mientras la línea se dibuja.
- **Un retraso nunca es un temporizador.** Las barras y el radar corren el resorte como curva dentro de un intervalo, y así un test puede esperar a que la pantalla se asiente.

En el bloque de navegación, el 19 de diciembre de 2026, con tests de widgets y grabado en Chrome:

- **El vuelo en una columna es un `Hero`** del navegador interno, con su propio `HeroController`. Lleva siempre el sprite de la fila, a la ida y a la vuelta: el lugar del arte puede no tener aún su imagen. La fila conserva su imagen montada y oculta mientras vuela; si no, al aterrizar la volvía a pedir y parpadeaba.
- **En dos paneles** una copia del sprite cruza en una capa sobre los dos paneles, en 400 ms con la curva de entrada, y sigue cada cuadro al lugar del arte, que se mueve mientras el panel aparece. Ese lugar queda vacío hasta que la copia aterriza.
- **Un vuelo pertenece a los paneles donde empezó.** Si la ventana pasa a una columna en pleno vuelo, el vuelo termina, y los paneles que vuelven no lo repiten: antes volaba otra vez y quedaban dos sprites.
- **Con movimiento reducido** no hay `HeroController` ni copia, y el detalle entra con un fundido de 150 ms en lugar de la transición de la plataforma. La bandera de Android ya acorta por sí sola la transición de Flutter; la de iOS no, y es la que se prueba.

El 19 de diciembre de 2026, al medir el presupuesto de rendimiento (AC-M6):

**Cómo se mide.** `integration_test/motion_performance_test.dart` arma la app sobre la API falsa del flujo de punta a punta ([0007](0007-toolchain-and-testing.md)) y mide con `watchPerformance` de `integration_test` los tiempos que el motor da de cada cuadro: construir, en el hilo de la interfaz, y pintar, en el de rasterizado. Los cuadros llegan cuando la app los pide, como en un dispositivo, y nunca porque el test bombea. Mide cinco momentos: la entrada del listado, recorrer tres páginas, abrir y cerrar un detalle cinco veces (el vuelo, la inundación de color y las barras, que empiezan mientras el sprite vuela y se miden juntos), cambiar la selección diez veces, solo con dos paneles, y pasar de barras a radar y de vuelta. Antes de tocar cada fila la trae a la vista, así que no depende de cuántas filas quepan en la ventana; la selección sí necesita los dos paneles, desde 840 px de ancho. Da el percentil 50, 90 y 99 de cada tiempo, elegidos como los elige `FrameTimingSummarizer`, y cuenta como perdido un cuadro que tarda más de 16 ms en construirse o en pintarse, y escribe el número y los tiempos de cada uno. Falla si en las páginas, los vuelos o la selección el percentil 90 de alguno de los dos pasa de 8 ms, o si en los vuelos o la selección se pierde un cuadro. Exige modo profile.

- En Android: `flutter drive --profile --no-dds --driver test_driver/integration_test.dart --target integration_test/motion_performance_test.dart -d <id>`. Sin `--no-dds` no puede contar las recolecciones de memoria.
- En Chrome, con chromedriver: `flutter drive --profile --wasm --no-headless --browser-dimension=1600x1024 --driver test_driver/integration_test.dart --target integration_test/motion_performance_test.dart -d web-server`. Sin `--no-headless` Chrome pinta sin GPU. Sin chromedriver: `flutter run --profile --wasm -d chrome -t integration_test/motion_performance_test.dart`, que abre una ventana de 1200 por 954 y escribe los números en la consola del navegador.

**Chrome 159**, en el equipo de desarrollo, un Mac con Apple silicon, con WebAssembly y `skwasm` aislado entre orígenes, en profile, a 1200 por 954 y con dos paneles, con `flutter run`. Una corrida representativa, antes de traer cada fila a la vista:

| Momento | Cuadros | Construir p50 / p90 / p99 (ms) | Pintar p50 / p90 / p99 (ms) | Perdidos |
|---|---|---|---|---|
| Entrada del listado | 61 | 0,41 / 0,51 / 4,75 | 0,94 / 1,21 / 5,65 | 1, el primero |
| Tres páginas | 113 | 0,25 / 1,40 / 2,00 | 1,00 / 1,31 / 4,54 | 0 |
| Abrir y cerrar un detalle cinco veces | 721 | 0,77 / 1,15 / 3,16 | 0,77 / 1,32 / 3,51 | 0 |
| Cambiar la selección diez veces | 1.121 | 0,78 / 1,17 / 2,99 | 0,70 / 1,00 / 2,33 | 0 |
| Barras y radar | 226 | 0,53 / 0,84 / 3,72 | 0,65 / 1,13 / 5,93 | 0 |

En cinco corridas el percentil 90 nunca pasó de 1,4 ms al construir ni de 1,7 ms al pintar. Cuatro pasaron enteras; en una se perdieron 2 de 725 cuadros al abrir y cerrar el detalle.

Tras traer cada fila a la vista, seis corridas más, en dos tandas de tres. El percentil 90 nunca pasó de 2,2 ms al construir ni de 1,8 ms al pintar, y el 99, de 5,5 ms, en ningún momento: el presupuesto de 8 ms se cumple con holgura. **Que no se pierda ningún cuadro en los vuelos no se cumple siempre**: tres de las seis corridas perdieron alguno, y todas lo hicieron con el equipo ocupado por otras corridas de tests, con una carga media de 6 a 12.

| Corrida | Abrir y cerrar cinco veces | Cambiar la selección diez veces |
|---|---|---|
| 1 | 1 de 719: construir 36,8 ms | 2 de 1.165: pintar 228,3 ms y construir 214,8 ms |
| 2 y 3 | 0 | 0 |
| 4 | 1 de 727, el noveno, al empezar el primer vuelo: pintar 16,6 ms | 0 |
| 5 | 0 | 1 de 1.191, a mitad de la selección: construir 19,8 ms |
| 6 | 0 | 0 |

Los cuadros perdidos no se repiten: caen en momentos distintos, en el hilo de construir unas veces y en el de pintar otras, y dos son pausas de más de 200 ms que ningún movimiento de 400 ms explica. Pero todas las corridas se hicieron con el equipo cargado y ninguna con una traza, así que no está probado que ninguno venga de la app: el de la corrida 4 cae justo al empezar el primer vuelo. Una séptima corrida, del agente revisor con carga media de 6, no perdió ninguno en los vuelos (0 de 734, percentil 90 de 1,22 ms al construir y 1,61 ms al pintar) ni en la selección (0 de 1.196); perdió uno en la entrada y otro al recorrer las páginas, momentos que el test no exige en cero. Sin una causa a la vista no hay test que escribir primero. Queda medirlo en un equipo sin otras cargas y con una traza de rendimiento, en Chrome y en el Android físico ([lista manual](../manual-checklist.md)). Hasta entonces el test exige cero, como dice AC-M6, y en este equipo cargado falla en la mitad de las corridas. Si en un equipo libre también se pierden cuadros sueltos, la traza dice si la causa es la app, que se arregla con su test, o el navegador, y en ese caso lo que cambia es el criterio, y lo decide Jorge.

**No corre en CI ni en un emulador.** Su resultado solo vale donde el pintado es el de la app: en Chrome de un equipo con GPU y en un dispositivo físico. Los equipos de GitHub no tienen GPU, así que su Chrome pinta con una GPU emulada en el procesador, como el emulador de Android: la medida fallaría o pasaría por el equipo y no por la app. Se corre a mano, antes de una versión y tras cambiar un movimiento, y el flujo de punta a punta de CI no la incluye.

La medida falla cuando debe: con 3 ms de más al pintar cada barra de las estadísticas, en Chrome el percentil 90 de construir sube a 20 ms al abrir un detalle y al cambiar la selección, y el test falla.

**Emulador de Android**, un teléfono con Android 16 (API 36) en el mismo Mac, con Impeller sobre OpenGL ES:

| Momento | Cuadros | Construir p50 / p90 / p99 (ms) | Pintar p50 / p90 / p99 (ms) |
|---|---|---|---|
| Entrada del listado | 40 | 0,46 / 0,71 / 5,71 | 16,51 / 17,62 / 22,38 |
| Tres páginas | 61 | 0,31 / 1,28 / 1,67 | 16,26 / 17,80 / 19,69 |
| Abrir y cerrar un detalle cinco veces | 448 | 0,56 / 0,91 / 2,52 | 16,51 / 17,89 / 21,79 |
| Barras y radar | 122 | 0,68 / 0,96 / 1,82 | 1,45 / 1,96 / 17,37 |

Construir cumple de sobra. Pintar no se puede medir ahí: en casi todos los momentos el percentil 50 es 16,3 a 16,6 ms, que es un refresco de la pantalla de 60 Hz del emulador, con Impeller y también con Skia, aunque lo que se pinta cambia mucho de un momento a otro y en Chrome los mismos cuadros se pintan en 1 ms. El tiempo de pintar del emulador incluye la espera de su GPU emulada por cada refresco; no mide la app. Por eso el test falla en el emulador, y el presupuesto en Android queda por medir en un dispositivo físico de gama baja, con el mismo comando ([lista manual](../manual-checklist.md)).

## Qué sacrificamos

- Más código propio que con un paquete: cerca de cincuenta líneas por el vuelo en dos paneles y otras tantas por el escalonado.
- Cada momento necesita dos caminos, con y sin movimiento.
- El vuelo en una columna dura lo que dure la transición de la plataforma, no un token.

## Qué nos haría cambiar

- Ilustraciones animadas hechas por un diseñador: entraría `rive` o `lottie` para esas piezas.
- Mediciones que no cumplan el presupuesto: se quita primero la inundación de color y después el escalonado.
