# 0005. Estado con Cubit

## Contexto

La prueba exige Cubit de `flutter_bloc` (B-4) y pregunta por el flujo "UI, estado, datos" y por el acoplamiento entre capas (P-3). La elección de Cubit no está en discusión; lo que se decide aquí es la forma de cada estado y cómo se coordinan las peticiones.

## Opciones para la forma del estado

1. **Una clase única con un campo de estado.** Los datos anteriores sobreviven a cada emisión.
2. **Clases selladas, una por estado.** Cada estado lleva solo sus propios datos, y el compilador obliga a tratarlos todos.

## Decisión

Hay tres Cubits. Los tres importan `package:bloc`, no `flutter_bloc`; las pantallas son las que usan `flutter_bloc` para escucharlos (G-A4).

**Listado: una clase única.** Lleva el estado de la carga inicial, los ítems, cuántas páginas se han pedido en esta sesión, si hay una página en curso, si se llegó al final, el fallo de la última página pedida, si se está actualizando y el fallo de la última actualización. Lleva también el total de la API y cuántos detalles hay guardados, que el encabezado necesita (AC-L15). Se elige porque los ítems ya cargados deben sobrevivir al fallo de una página posterior (AC-L10).

**Detalle: clases selladas.** Cargando, cargado, no encontrado, sin conexión y fallo. Cada estado es excluyente y tiene datos propios, y la pantalla los resuelve con un `switch` exhaustivo.

**Conexión: un valor.** Dice si hay que mostrar el aviso de AC-O1. Pasa a "sin conexión" cuando el monitor del sistema reporta que no hay red o cuando un intento de red falla por falta de conexión. Vuelve a "con conexión" cuando el monitor reporta red o cuando un intento de red llega. Un intento que falla por falta de conexión no cuenta si su petición empezó antes de que el monitor reportara red: es el fallo de una petición que salió sin conexión y no dice nada de la conexión de ahora. Por eso cada resultado de red dice cuándo empezó su petición, y así el aviso no se queda puesto por un fallo viejo (AC-O10). El Cubit recibe el mismo reloj que el repositorio y recuerda cuándo volvió la red por última vez, es decir, cuándo el monitor reportó red después de haber reportado que no la había. El primer reporte del monitor no es un regreso: un fallo cuya petición empezó antes de ese primer reporte sí cuenta, porque nada dice que saliera sin red. Esa única regla cubre páginas, actualizaciones, detalles, imágenes y revalidaciones por detrás, así que los otros dos Cubits no tienen que proteger el aviso. Fuera de ese caso manda la última señal, venga de donde venga.

Dos límites del aviso quedan decididos así:

- **Una respuesta que llega siempre cuenta.** Aunque su petición empezara antes de que el sistema reportara que no hay red, haber recibido una respuesta es evidencia de conexión, y quita el aviso. Se mantiene a propósito: lo que el sistema reporta puede estar equivocado y el resultado de una petición es lo que manda (AC-N4). Si de verdad no hay red, el siguiente fallo vuelve a ponerlo.
- **El reloj es el del sistema.** Si retrocede después de un regreso de la red, las peticiones que empiecen entonces parecen anteriores a ese regreso y sus fallos reales se ignoran, hasta el siguiente reporte del monitor o la siguiente respuesta. Es un límite aceptado: un reloj que solo avanza no da fechas, y el momento en que empieza una petición es una fecha en el contrato; cambiarlo por un caso raro no compensa.

El Cubit de conexión vive en su propia feature, `lib/connection/`, y su estado reutiliza el tipo del dominio que nombra esos dos valores.

### El contrato que consumen

El repositorio separa leer de sincronizar ([0003](0003-cache-policy.md)):

| Operación | Qué hace |
|---|---|
| Observar el listado | Stream con lo guardado en la base, en el orden de la API, con si hay página siguiente, el total que reporta la API y cuántos detalles hay guardados. Emite cada vez que la base cambia |
| Asegurar una página | Vigente: no hace nada. Vencida: termina de inmediato y revalida por detrás. Ausente: la pide y espera; si falla, lanza un fallo tipado. No devuelve nada: la página llega por el stream |
| Observar un detalle | Stream con el detalle guardado, o nada si no existe |
| Asegurar un detalle | La misma política que una página. No devuelve nada. Acepta una señal de cancelación |
| Obtener una imagen | Devuelve los bytes guardados, o la descarga, la guarda y la devuelve ([0004](0004-offline-on-web.md)). Una imagen que no existe se recuerda 24 horas |
| Actualizar | Vuelve a pedir la primera página y marca las demás como vencidas (AC-L14). No devuelve nada |
| Resultados de red | Stream que avisa si cada petición llegó o falló por falta de conexión, y cuándo empezó. Es por donde se conoce el fallo de una revalidación por detrás. No repite lo ya emitido: se escucha antes de asegurar nada |

Una petición que termina sin una respuesta completa antes del tiempo máximo se clasifica como sin conexión, en todas las plataformas: en Web el navegador no da el motivo (AC-N2).

### Paginación

El Cubit del listado tiene **dos suscripciones**. Una, al stream del listado, que es la única fuente de lo que muestra. Otra, al monitor de conexión, que solo le dice cuándo vuelve la red.

El Cubit lleva una sola cuenta: cuántas páginas ha pedido en esta sesión. Todo lo demás lo lee del último listado que entregó el stream, con una regla que vive en el dominio y se escribe una sola vez. Las páginas tienen 20 ítems (AC-L1), y ese tamaño es una constante del dominio.

1. Al abrir, asegura la primera página. El estado sale de "cargando" cuando esa llamada terminó y el stream ya entregó un listado que tiene ítems o que se sabe vacío; las dos cosas pueden ocurrir en cualquier orden. "Vacío" sale del stream: la primera página está guardada y no tiene ítems. Que todavía no hayan llegado filas no es vacío.
2. Lo que ve la pantalla son los ítems de las primeras páginas del stream, tantas como se han pedido en esta sesión: con `n` páginas pedidas, los primeros `n` por 20 ítems. Así una página guardada aparece en cuanto se llega a ella, sin petición si está vigente, y una última página que cambia de tamaño al revalidarse se sigue bien, cosa que una suma de conteos no lograría.
3. Pedir la página siguiente no hace nada si ya hay una operación en curso (AC-L9). Cubit no tiene transformadores de eventos, así que este bloqueo es explícito y lleva su propio test. Tampoco hace nada mientras el stream no haya entregado todas las páginas ya pedidas: la llamada que asegura una página puede terminar antes de que lleguen sus filas, y hasta entonces no se sabe si hay otra después. Sin esa espera se pediría una página antes de ver la anterior, y una más allá del final (AC-L11).
4. Una página vencida no bloquea: asegurarla devuelve de inmediato y su revalidación reemplaza solo sus filas en la base, que llegan por el stream (AC-O6).
5. Si asegurar una página ausente falla, se registra el fallo de página y los ítems quedan (AC-L10). Si el fallo es por falta de conexión, el pie pide conexión (AC-O8). Tras un fallo no hay otro intento automático, tampoco el de llenar la pantalla (AC-L12): solo el botón de reintentar o el regreso de la red. Reintentar vuelve a asegurar la página que falló. En el estado vacío pide la primera página tenga la edad que tenga, como hace actualizar, para que ese botón siempre haga una petición (AC-L7).
6. Actualizar (AC-L14) vuelve a pedir la primera página, deja en una página lo pedido en esta sesión y lleva el listado al inicio. Si falla, no cambia nada más: el motivo queda en un campo propio, aparte del fallo de página, porque los ítems y las páginas pedidas siguen como estaban. Una actualización pedida mientras corre otra operación no se pierde: espera y corre a continuación. Pedida mientras corre o espera otra actualización, no hace nada.
7. Se llegó al fin de la lista cuando la última página guardada no tiene siguiente y las páginas pedidas en esta sesión cubren todo lo guardado (AC-L11). Si quedan ítems guardados más allá, son páginas por pedir.

**Al volver la red.** Los Cubits del listado y del detalle escuchan el monitor de conexión del dominio. Cuando pasa de "sin red" a "con red", cada uno vuelve a asegurar lo que muestra: el listado, las páginas ya pedidas en esta sesión, en orden; el detalle, su id. Lo vigente no genera peticiones, lo vencido se revalida y lo que había fallado por falta de conexión se reintenta (AC-O10). Así el aviso no se queda pegado tras una revalidación que falló por detrás. El monitor nunca impide una petición (G-D6).

**Operaciones de una en una.** Todo lo que el Cubit del listado le pide al repositorio es una operación: abrir, la página siguiente, reintentar, actualizar y la pasada que vuelve a asegurar las páginas cuando vuelve la red. Las reglas son pocas y valen para todas:

1. Corre una sola a la vez. Mientras corre una, pedir la página siguiente y reintentar no hacen nada (AC-L9), y una actualización espera y corre a continuación (AC-L14). El estado dice que se está actualizando desde que la actualización se acepta, espere o corra, para que la pantalla lo muestre todo ese tiempo. Hay una excepción a "no hacen nada": la página siguiente pedida mientras corre la pasada que no muestra nada (regla 3). Esa pasada termina sin emitir un estado, así que la pantalla no tendría con qué volver a pedir: la petición se guarda y se hace cuando la pasada termina, si todavía hay una página que pedir (AC-L12). Una actualización que entra antes la descarta.
2. Una operación que falla por falta de conexión, si la red volvió mientras corría, se repite: la misma operación, sea una página, la primera página, una actualización o el reintento del estado vacío. Su petición salió antes de que hubiera red, así que ese fallo no se muestra. Se repite una vez por cada regreso de la red observado: si el nuevo intento falla sin que la red haya vuelto otra vez, ese fallo sí se muestra (AC-O10).
3. Cuando una operación termina habiendo visto volver la red, y cuando la red vuelve sin ninguna en curso, se vuelven a asegurar las páginas de esta sesión desde la primera: lo vigente no pide nada y lo vencido se revalida, sin ningún cambio que mostrar. Una página que había fallado por falta de conexión se vuelve a pedir, y se muestra en curso. Una que falló por otro motivo se queda como está hasta que alguien reintente: solo se aseguran las anteriores. Si la operación terminó ella misma por falta de conexión, no hay pasada: ese fallo es de ahora. Si hay una actualización esperando, corre antes que la pasada.
4. Al volver la red, el fallo de una actualización que se estaba mostrando desaparece y la actualización no se repite: el listado nunca vuelve a una sola página sin que alguien lo pida.
5. Tras `close()` nada corre y nada se emite. El Cubit se cierra antes de esperar nada, para que una petición que termina en ese momento ya lo encuentre cerrado, y la pasada se detiene en la página que tenía en curso.

El Cubit del detalle sigue la regla 2 para su única petición. Cuando la red vuelve sin petición en curso, solo vuelve a pedir un detalle que estaba en "sin conexión", y vuelve a asegurar el que se está mostrando, que así se revalida si está vencido. "No encontrado" y "fallo" se quedan como están: ninguno de los dos falló por falta de conexión, así que el regreso de la red no dice nada nuevo sobre ellos. Un 404 es una respuesta, y un tiempo agotado o un error del servidor esperan a que alguien reintente. También se cierra antes de esperar nada.

**Límite conocido.** Justo después de actualizar, y antes de que el stream entregue la primera página nueva, la pantalla todavía ve la página anterior completa. Si en ese instante se pide la página siguiente, se pide la segunda aunque la primera nueva resulte ser la última. No hace daño: el repositorio guarda una página más allá del final como una página sin ítems y sin siguiente.

**Lo que esto le pide al bloque de pantallas.** Las imágenes no pasan por estos Cubits. Una imagen que falló por falta de conexión tiene que volver a pedirse cuando vuelve la red: el aviso ya no la tapa y nada más la reintenta.

### Alcance

El Cubit del listado y el de conexión viven mientras viva la app, para conservar ítems y posición al navegar. Hay un Cubit de detalle por cada id abierto, creado con la ruta: se suscribe al stream de ese detalle, lo asegura, y al cerrarse cancela la suscripción y dispara la señal de cancelación de la petición en curso (AC-N1). La señal es una por Cubit y sirve para todas sus llamadas: al abrir, al reintentar y al volver la red.

**Qué se ve desde el primer instante** (AC-D7). El número, siempre: es el id de la ruta. El nombre y el sprite, cuando el Pokémon ya se conoce: porque se llegó desde su fila y la composición de `lib/app/` le entrega al detalle esa entrada del listado, o porque su detalle está guardado y es el primer evento del stream. En un enlace directo a un Pokémon nunca guardado, aparecen cuando llega el detalle.

**Orden de creación.** El Cubit de conexión escucha los resultados de red desde que se crea, y esos resultados no se repiten. Tiene que existir antes de que cualquier otro Cubit pida algo a la red: la composición de `lib/app/` lo crea al arrancar, sin esperar a que una pantalla lo lea, y lo comprueba con un test en su bloque.

**Errores que no son fallos.** Un error que no es uno de los cinco fallos del dominio es un defecto. El Cubit lo pasa al punto único de reporte (AC-N5) y lo muestra como respuesta inesperada, para que ninguna pantalla se quede esperando.

### Lo que fija el contrato

El enunciado y esta decisión dejaban abiertos varios puntos. El contrato de `pokedex_domain` los fija, y su documentación es la referencia:

1. **Páginas.** Se numeran desde cero y se aseguran en orden, sin saltar ninguna; el repositorio no lo comprueba. La ventana de una sesión, el fin de la lista y el vacío salen del listado del stream, nunca de lo que devuelve una llamada.
2. **Orden de llegada.** Asegurar algo ausente escribe en la base antes de terminar. El stream puede emitirlo antes o después de que la llamada termine.
3. **Listado.** Trae el total de la API, sin valor hasta que hay una página guardada, y cuántos detalles hay guardados, incluidos los abiertos por enlace directo. Cada fila trae los tipos de su detalle guardado, uno o dos en el orden de PokéAPI. Una fila sin tipos es una fila sin abrir: un detalle sin tipos es una respuesta inesperada y no se guarda. "Hay página siguiente" vale sí cuando no hay nada guardado.
4. **Imágenes.** Se piden por la dirección que traen las entidades; la del sprite la arma la capa de datos a partir del id. Una imagen que no existe lanza "no encontrado" y se recuerda 24 horas; después se vuelve a preguntar.
5. **Cancelación.** Asegurar un detalle con la señal ya disparada no pide nada. Dispararla con la petición en curso la aborta: no se escribe nada, no se avisa nada y la llamada termina sin fallo. También aborta la revalidación por detrás. Una petición termina cuando su respuesta está completa: desde ahí se escribe y se avisa, diga lo que diga la señal.
6. **Resultados de red.** Cubren páginas, detalles e imágenes. Una respuesta completa, con cualquier código, es "llegó". Un tiempo agotado o una cancelación no avisan nada. Cada resultado lleva el momento en que empezó su petición, según el reloj que recibe el repositorio; el aviso de conexión lo compara con ese mismo reloj.
7. **Clasificación de fallos.** Sin respuesta completa antes del tiempo máximo: sin conexión, en todas las plataformas. Solo asegurar un detalle y obtener una imagen lanzan "no encontrado"; un 404 en una página es error del servidor, igual que cualquier otro código que no sea de éxito. Un cuerpo que no se entiende o un tipo desconocido: respuesta inesperada. Los fallos no llevan datos ni texto. El 404 de un detalle no se recuerda.
8. **Actualizar.** Si falla, lanza el fallo y no cambia nada de lo guardado: ninguna página queda marcada como vencida.
9. **Monitor de conexión.** Emite primero el estado actual y nunca repite un estado. El primer evento no es un regreso de la red.
10. **Peticiones simultáneas.** El repositorio no las unifica: pedir una sola vez la misma página es cosa del Cubit (AC-L9).
11. **Streams.** No emiten errores. Un fallo de red se conoce por la llamada que lo esperaba o por los resultados de red. Un error de la base de datos es un defecto y va al punto único de reporte (AC-N5).
12. **Detalle.** Altura y peso llegan ya en metros y kilogramos. El detalle trae también la dirección de su sprite, para que uno guardado lo muestre desde el primer instante (AC-D7). Cada habilidad es un valor con su nombre y si es la oculta (AC-D8).

### Flujo

La pantalla llama un método del Cubit. El Cubit pide sincronizar al contrato del repositorio. El repositorio escribe en la base. La base emite por el stream, el Cubit emite un estado y la pantalla se reconstruye. Los Cubits no conocen widgets, HTTP ni la base de datos (G-A3 a G-A5).

## Qué sacrificamos

- El bloqueo de paginación es código propio, donde Bloc ofrecería transformadores ya probados.
- No queda un registro de eventos para depurar.
- El dato remoto tarda una escritura más en llegar a la pantalla, porque pasa por la base.

## Qué nos haría cambiar

- Una búsqueda con espera entre teclas o cancelación entre peticiones: esa pantalla pasaría a Bloc con transformadores.
- Datos en tiempo real: llegarían al mismo stream, escritos en la base por otro origen, sin tocar los Cubits.
