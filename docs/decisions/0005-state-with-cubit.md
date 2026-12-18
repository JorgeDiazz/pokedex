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

**Conexión: un valor.** Dice si hay que mostrar el aviso de AC-O1. Pasa a "sin conexión" cuando el monitor del sistema reporta que no hay red o cuando un intento de red falla por falta de conexión. Vuelve a "con conexión" cuando el monitor reporta red o cuando un intento de red llega. Un intento que falla por falta de conexión no cuenta si su petición empezó antes de que el monitor reportara red: es el fallo de una petición que salió sin conexión y no dice nada de la conexión de ahora. Por eso cada resultado de red dice cuándo empezó su petición, y así el aviso no se queda puesto por un fallo viejo (AC-O10). Fuera de ese caso manda la última señal, venga de donde venga. Vive en su propia feature, `lib/connection/`, y su estado reutiliza el tipo del dominio que nombra esos dos valores.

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
3. Pedir la página siguiente no hace nada si ya hay una petición en curso (AC-L9). Cubit no tiene transformadores de eventos, así que este bloqueo es explícito y lleva su propio test. Tampoco hace nada mientras el stream no haya entregado todas las páginas ya pedidas: la llamada que asegura una página puede terminar antes de que lleguen sus filas, y hasta entonces no se sabe si hay otra después. Sin esa espera se pediría una página antes de ver la anterior, y una más allá del final (AC-L11).
4. Una página vencida no bloquea: asegurarla devuelve de inmediato y su revalidación reemplaza solo sus filas en la base, que llegan por el stream (AC-O6).
5. Si asegurar una página ausente falla, se registra el fallo de página y los ítems quedan (AC-L10). Si el fallo es por falta de conexión, el pie pide conexión (AC-O8). Tras un fallo no hay otro intento automático, tampoco el de llenar la pantalla (AC-L12): solo el botón de reintentar o el regreso de la red. Reintentar vuelve a asegurar la página que falló. En el estado vacío pide la primera página tenga la edad que tenga, como hace actualizar, para que ese botón siempre haga una petición (AC-L7).
6. Actualizar (AC-L14) vuelve a pedir la primera página, deja en una página lo pedido en esta sesión y lleva el listado al inicio. Si falla, no cambia nada más: el motivo queda en un campo propio, aparte del fallo de página, porque los ítems y las páginas pedidas siguen como estaban. Una actualización pedida mientras llega una página no se pierde: espera y corre cuando esa página termina. Pedida mientras corre otra actualización, no hace nada.
7. Se llegó al fin de la lista cuando la última página guardada no tiene siguiente y las páginas pedidas en esta sesión cubren todo lo guardado (AC-L11). Si quedan ítems guardados más allá, son páginas por pedir.

**Al volver la red.** Los Cubits del listado y del detalle escuchan el monitor de conexión del dominio. Cuando pasa de "sin red" a "con red", cada uno vuelve a asegurar lo que muestra: el listado, las páginas ya pedidas en esta sesión, en orden; el detalle, su id. Lo vigente no genera peticiones, lo vencido se revalida y lo que había fallado se reintenta (AC-O10). Así el aviso no se queda pegado tras una revalidación que falló por detrás. El monitor nunca impide una petición (G-D6).

Si la red vuelve mientras hay una petición en curso, el regreso se recuerda. Esa petición salió sin red y todavía puede fallar por eso, y el monitor no va a repetir el aviso. Cuando termina, llegue o falle, el Cubit vuelve a asegurar lo que muestra antes de dar su resultado: el listado desde la primera página, el detalle su id. Así un fallo que la red ya resolvió no llega a la pantalla. En el listado vale igual para la primera página, para una página siguiente y para una actualización; si además hay una actualización esperando, corre primero ella.

El estado "no encontrado" no se reintenta al volver la red: una respuesta ya dijo que ese Pokémon no existe, así que no se hace ninguna petición ni cambia el estado.

### Alcance

El Cubit del listado y el de conexión viven mientras viva la app, para conservar ítems y posición al navegar. Hay un Cubit de detalle por cada id abierto, creado con la ruta: se suscribe al stream de ese detalle, lo asegura, y al cerrarse cancela la suscripción y dispara la señal de cancelación de la petición en curso (AC-N1). La señal es una por Cubit y sirve para todas sus llamadas: al abrir, al reintentar y al volver la red.

**Qué se ve desde el primer instante** (AC-D7). El número, siempre: es el id de la ruta. El nombre y el sprite, cuando el Pokémon ya se conoce: porque se llegó desde su fila y la composición de `lib/app/` le entrega al detalle esa entrada del listado, o porque su detalle está guardado y es el primer evento del stream. En un enlace directo a un Pokémon nunca guardado, aparecen cuando llega el detalle.

**Orden de creación.** El Cubit de conexión escucha los resultados de red desde que se crea, y esos resultados no se repiten. Tiene que existir antes de que cualquier otro Cubit pida algo a la red: la composición de `lib/app/` lo crea al arrancar, sin esperar a que una pantalla lo lea, y lo comprueba con un test en su bloque.

**Errores que no son fallos.** Un error que no es uno de los cinco fallos del dominio es un defecto. El Cubit lo pasa al punto único de reporte (AC-N5) y lo muestra como respuesta inesperada, para que ninguna pantalla se quede esperando.

### Lo que fija el contrato

El enunciado y esta decisión dejaban abiertos varios puntos. El contrato de `pokedex_domain` los fija, y su documentación es la referencia:

1. **Páginas.** Se numeran desde cero y se aseguran en orden, sin saltar ninguna; el repositorio no lo comprueba. La ventana de una sesión, el fin de la lista y el vacío salen del listado del stream, nunca de lo que devuelve una llamada.
2. **Orden de llegada.** Asegurar algo ausente escribe en la base antes de terminar. El stream puede emitirlo antes o después de que la llamada termine.
3. **Listado.** Trae el total de la API, sin valor hasta que hay una página guardada, y cuántos detalles hay guardados, incluidos los abiertos por enlace directo. Una fila sin tipo es una fila sin abrir: un detalle sin tipos es una respuesta inesperada y no se guarda. "Hay página siguiente" vale sí cuando no hay nada guardado.
4. **Imágenes.** Se piden por la dirección que traen las entidades; la del sprite la arma la capa de datos a partir del id. Una imagen que no existe lanza "no encontrado" y se recuerda 24 horas; después se vuelve a preguntar.
5. **Cancelación.** Asegurar un detalle con la señal ya disparada no pide nada. Dispararla con la petición en curso la aborta: no se escribe nada, no se avisa nada y la llamada termina sin fallo. También aborta la revalidación por detrás. Una petición termina cuando su respuesta está completa: desde ahí se escribe y se avisa, diga lo que diga la señal.
6. **Resultados de red.** Cubren páginas, detalles e imágenes. Una respuesta completa, con cualquier código, es "llegó". Un tiempo agotado o una cancelación no avisan nada. Cada resultado lleva el momento en que empezó su petición, según el reloj que recibe el repositorio; el aviso de conexión lo compara con ese mismo reloj.
7. **Clasificación de fallos.** Sin respuesta completa antes del tiempo máximo: sin conexión, en todas las plataformas. Solo asegurar un detalle y obtener una imagen lanzan "no encontrado"; un 404 en una página es error del servidor, igual que cualquier otro código que no sea de éxito. Un cuerpo que no se entiende o un tipo desconocido: respuesta inesperada. Los fallos no llevan datos ni texto. El 404 de un detalle no se recuerda.
8. **Actualizar.** Si falla, lanza el fallo y no cambia nada de lo guardado: ninguna página queda marcada como vencida.
9. **Monitor de conexión.** Emite primero el estado actual y nunca repite un estado. El primer evento no es un regreso de la red.
10. **Peticiones simultáneas.** El repositorio no las unifica: pedir una sola vez la misma página es cosa del Cubit (AC-L9).
11. **Streams.** No emiten errores. Un fallo de red se conoce por la llamada que lo esperaba o por los resultados de red. Un error de la base de datos es un defecto y va al punto único de reporte (AC-N5).
12. **Detalle.** Altura y peso llegan ya en metros y kilogramos. El detalle trae también la dirección de su sprite, para que uno guardado lo muestre desde el primer instante (AC-D7).

### Flujo

La pantalla llama un método del Cubit. El Cubit pide sincronizar al contrato del repositorio. El repositorio escribe en la base. La base emite por el stream, el Cubit emite un estado y la pantalla se reconstruye. Los Cubits no conocen widgets, HTTP ni la base de datos (G-A3 a G-A5).

## Qué sacrificamos

- El bloqueo de paginación es código propio, donde Bloc ofrecería transformadores ya probados.
- No queda un registro de eventos para depurar.
- El dato remoto tarda una escritura más en llegar a la pantalla, porque pasa por la base.

## Qué nos haría cambiar

- Una búsqueda con espera entre teclas o cancelación entre peticiones: esa pantalla pasaría a Bloc con transformadores.
- Datos en tiempo real: llegarían al mismo stream, escritos en la base por otro origen, sin tocar los Cubits.
