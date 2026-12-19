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

- El presupuesto de rendimiento: nada se ha medido en un dispositivo.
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

## Qué sacrificamos

- Más código propio que con un paquete: cerca de cincuenta líneas por el vuelo en dos paneles y otras tantas por el escalonado.
- Cada momento necesita dos caminos, con y sin movimiento.
- El vuelo en una columna dura lo que dure la transición de la plataforma, no un token.

## Qué nos haría cambiar

- Ilustraciones animadas hechas por un diseñador: entraría `rive` o `lottie` para esas piezas.
- Mediciones que no cumplan el presupuesto: se quita primero la inundación de color y después el escalonado.
