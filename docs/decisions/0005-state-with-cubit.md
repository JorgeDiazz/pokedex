# 0005. Estado con Cubit

## Contexto

La prueba exige Cubit de `flutter_bloc` (B-4) y pregunta por el flujo "UI, estado, datos" y por el acoplamiento entre capas (P-3). La elección de Cubit no está en discusión; lo que se decide aquí es la forma de cada estado y cómo se coordinan las peticiones.

## Opciones para la forma del estado

1. **Una clase única con un campo de estado.** Los datos anteriores sobreviven a cada emisión.
2. **Clases selladas, una por estado.** Cada estado lleva solo sus propios datos, y el compilador obliga a tratarlos todos.

## Decisión

Hay tres Cubits. Los tres importan `package:bloc`, no `flutter_bloc`; las pantallas son las que usan `flutter_bloc` para escucharlos (G-A4).

**Listado: una clase única.** Lleva el estado de la carga inicial, los ítems, cuántos ítems se han pedido en esta sesión, si hay una página en curso, si se llegó al final, el fallo de la última página pedida y si se está actualizando. Se elige porque los ítems ya cargados deben sobrevivir al fallo de una página posterior (AC-L10).

**Detalle: clases selladas.** Cargando, cargado, no encontrado, sin conexión y fallo. Cada estado es excluyente y tiene datos propios, y la pantalla los resuelve con un `switch` exhaustivo.

**Conexión: un valor.** Dice si hay que mostrar el aviso de AC-O1. Pasa a "sin conexión" cuando el monitor del sistema reporta que no hay red o cuando un intento de red falla por falta de conexión. Vuelve a "con conexión" cuando el monitor reporta red o cuando un intento de red llega.

### El contrato que consumen

El repositorio separa leer de sincronizar ([0003](0003-cache-policy.md)):

| Operación | Qué hace |
|---|---|
| Observar el listado | Stream con lo guardado en la base, en el orden de la API, y con si hay página siguiente. Emite cada vez que la base cambia |
| Asegurar una página | Vigente: no hace nada. Vencida: devuelve de inmediato y revalida por detrás. Ausente: la pide y espera; si falla, lanza un fallo tipado. Devuelve cuántos ítems tiene la página y si hay siguiente |
| Observar un detalle | Stream con el detalle guardado, o nada si no existe |
| Asegurar un detalle | La misma política que una página. Acepta una señal de cancelación |
| Obtener una imagen | Devuelve los bytes guardados, o la descarga, la guarda y la devuelve ([0004](0004-offline-on-web.md)) |
| Actualizar | Vuelve a pedir la primera página y marca las demás como vencidas (AC-L14) |
| Resultados de red | Stream que avisa si cada intento de red llegó o falló por falta de conexión. Es por donde se conoce el fallo de una revalidación por detrás |

En Web, una petición que falla sin respuesta se clasifica como sin conexión, porque el navegador no da el motivo (AC-N2).

### Paginación

El Cubit del listado tiene **una sola suscripción**, al stream del listado.

1. Al abrir, asegura la primera página. El estado sale de "cargando" cuando esa llamada terminó y el stream ya entregó sus filas. "Vacío" sale del resultado de la llamada, cero ítems, y no de que todavía no hayan llegado filas.
2. Lo que ve la pantalla son los ítems del stream, recortados a los que ya se pidieron en esta sesión. Así una página guardada aparece en cuanto se llega a ella, sin petición si está vigente.
3. Pedir la página siguiente no hace nada si ya se está esperando una página ausente (AC-L9). Cubit no tiene transformadores de eventos, así que este bloqueo es explícito y lleva su propio test.
4. Una página vencida no bloquea: asegurarla devuelve de inmediato y su revalidación reemplaza solo sus filas en la base, que llegan por el stream (AC-O6).
5. Si asegurar una página ausente falla, se registra el fallo de página y los ítems quedan (AC-L10). Si el fallo es por falta de conexión, el pie pide conexión (AC-O8). Tras un fallo no hay otro intento automático, tampoco el de llenar la pantalla (AC-L12): solo el botón de reintentar o el regreso de la red.
6. Actualizar (AC-L14) vuelve a pedir la primera página, deja en una página lo pedido en esta sesión y lleva el listado al inicio. El fin de la lista sale de "hay página siguiente", que viaja en el stream (AC-L11).

**Al volver la red.** Los Cubits del listado y del detalle escuchan el monitor de conexión del dominio. Cuando pasa de "sin red" a "con red", cada uno vuelve a asegurar lo que muestra: el listado, las páginas ya pedidas en esta sesión, en orden; el detalle, su id. Lo vigente no genera peticiones, lo vencido se revalida y lo que había fallado se reintenta (AC-O10). Así el aviso no se queda pegado tras una revalidación que falló por detrás. El monitor nunca impide una petición (G-D6).

### Alcance

El Cubit del listado y el de conexión viven mientras viva la app, para conservar ítems y posición al navegar. Hay un Cubit de detalle por cada id abierto, creado con la ruta: se suscribe al stream de ese detalle, lo asegura, y al cerrarse cancela la suscripción y dispara la señal de cancelación de la petición en curso (AC-N1).

### Flujo

La pantalla llama un método del Cubit. El Cubit pide sincronizar al contrato del repositorio. El repositorio escribe en la base. La base emite por el stream, el Cubit emite un estado y la pantalla se reconstruye. Los Cubits no conocen widgets, HTTP ni la base de datos (G-A3 a G-A5).

## Qué sacrificamos

- El bloqueo de paginación es código propio, donde Bloc ofrecería transformadores ya probados.
- No queda un registro de eventos para depurar.
- El dato remoto tarda una escritura más en llegar a la pantalla, porque pasa por la base.

## Qué nos haría cambiar

- Una búsqueda con espera entre teclas o cancelación entre peticiones: esa pantalla pasaría a Bloc con transformadores.
- Datos en tiempo real: llegarían al mismo stream, escritos en la base por otro origen, sin tocar los Cubits.
