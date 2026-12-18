# 0003. Persistencia y política de caché

## Contexto

La app debe funcionar sin conexión con datos guardados (B-3), en móvil y en Chrome (B-5). El README debe explicar qué se guarda, cómo se versiona e invalida y cómo se resuelve el conflicto entre lo guardado y lo remoto (P-4).

El motor de almacenamiento es la elección más cara de cambiar después: hay datos en los equipos de los usuarios. Por eso se elige el de un proyecto grande desde el inicio ([0001](0001-architecture.md)).

Verificado el 17 de diciembre de 2026:

- La API declara una vigencia de 24 horas en sus cabeceras. De una respuesta de detalle de hasta 500 KB usamos unos 4 KB.
- La API responde 304 a peticiones condicionales, pero no expone la cabecera `ETag` al navegador.
- `drift` 2.36, su generador y `drift_flutter` resuelven junto con `build_runner` y `json_serializable` en Flutter 3.50.3, generan código y compilan para Web, también con `--wasm`. Los tests abren SQLite en memoria en macOS sin instalar nada. Resolver el conjunto completo de dependencias es la primera tarea del andamiaje.

## Opciones de almacenamiento

1. **`drift`.** SQLite con tablas tipadas, consultas que se observan como streams, versión de esquema y herramientas para probar migraciones. En Web necesita dos archivos adicionales.
2. **`hive_ce`.** Clave-valor. Simple y compatible con Web. Sin consultas ni relaciones, sin migraciones, y carga en memoria todos los valores de una caja al abrirla.
3. **`shared_preferences`.** En Web es localStorage: poco espacio y solo texto.
4. **`hydrated_bloc`.** Persiste el estado de los Cubits. Mezcla persistencia con estado y no permite una política por dato.

## Decisión

`drift`, dentro del paquete de datos. El paquete depende solo de `drift`, que es Dart puro, y la clase de la base recibe su conexión desde fuera: la app le pasa la de `drift_flutter` y los tests una en memoria. Los Cubits y las pantallas no saben que existe.

**La base de datos local es la única fuente de lo que se pinta** (G-D7). El repositorio separa dos cosas:

- **Leer.** Streams que salen de consultas a la base y emiten cada vez que cambia.
- **Sincronizar.** Pedir a la API y escribir en la base. La pantalla nunca recibe una respuesta de red directamente.

**Qué se guarda:**

| Tabla | Contenido |
|---|---|
| Entradas del listado | Posición en la API, id y nombre |
| Páginas del listado | Desplazamiento, fecha de guardado y si hay página siguiente |
| Total del listado | Una sola fila con el total que reporta la API. Se escribe con cada página, así que siempre es el de la última que se guardó |
| Detalles | Los campos de AC-D1 en columnas tipadas: tipos, medidas y las seis estadísticas. Las habilidades como lista. Fecha de guardado |
| Imágenes | URL, bytes, fecha de guardado y fecha de último uso ([0004](0004-offline-on-web.md)) |
| Imágenes que no existen | URL y fecha en que el servidor respondió que no existe. A las 24 horas se vuelve a preguntar |

Las fechas se guardan en milisegundos. Las columnas de fecha de `drift` guardan segundos enteros: con ellas una página vencía hasta un segundo antes de tiempo y dos escrituras del mismo segundo no tenían orden, lo que podía equivocar qué imagen sale primero. Por la misma razón el total tiene su propia fila en lugar de leerse de "la página guardada más tarde". Actualizar marca las demás páginas como vencidas llevando su fecha de guardado al inicio del tiempo.

**Versionado** (AC-O7, G-D4). Cada versión del esquema se exporta a un archivo en el repositorio con las herramientas de `drift`, que además generan el test de migración. Un test falla si el esquema del código no coincide con el último exportado. Como todo lo guardado es una copia de la API, la estrategia por defecto ante una versión desconocida es recrear las tablas: se pierde la caché, nunca el arranque. En la versión 1 no existe una versión anterior, así que el test cubre abrir desde una versión desconocida; los tests de migración empiezan con la versión 2.

**Política de sincronización**, la misma para páginas y detalles:

| Estado de lo guardado | Qué pasa al asegurar el dato |
|---|---|
| Vigente (menos de 24 h) | Nada. No hay petición |
| Vencido | Se devuelve de inmediato y se pide por detrás. Si responde, se reemplaza en la base. Si falla, queda lo guardado y se avisa por el stream de resultados de red |
| Ausente | Se pide y se espera. Si falla, un fallo tipado |

**En el listado la política se aplica página por página.** Las entradas se identifican por su posición en la API. Revalidar una página borra las filas de ese tramo y escribe las nuevas en una transacción, y no bloquea pedir la siguiente ([0005](0005-state-with-cubit.md)). Si la página revalidada ya no tiene siguiente, se borran las filas posteriores.

**Actualizar** (AC-L14). Vuelve a pedir la primera página y marca las demás como vencidas.

**Conflicto.** La API es de solo lectura, así que no hay nada que fusionar: lo remoto gana y reemplaza las filas.

**Imágenes.** No vencen: su URL identifica el contenido, así que solo salen por el tope. Al guardar una, si el total pasa de 50 MB se borran las de último uso más antiguo (AC-O12). Si el servidor responde que una imagen no existe, eso también se guarda, para no repetir la petición (AC-L13). Ese recuerdo dura 24 horas: después se vuelve a preguntar, por si la imagen ya existe.

**Aviso de datos guardados.** Con datos vigentes no hay petición, así que ninguna petición puede revelar que falta la red. Por eso el aviso de AC-O1 se alimenta de dos señales: el monitor de conexión del sistema y el resultado del último intento de red. La señal del sistema nunca impide intentar una petición (AC-N4).

## En Web

- La carpeta `web/` lleva `sqlite3.wasm` y `drift_worker.js`, tomados de la release de `drift` que coincide con la versión instalada.
- El hosting envía las cabeceras de aislamiento de origen, con las que Chrome guarda la base en el sistema de archivos privado del navegador. Sin ellas `drift` usa IndexedDB, más lento y sin garantía de que una escritura quede guardada si la pestaña se cierra enseguida.
- Las cabeceras van en todas las rutas y desde el primer despliegue. Una sola carga sin ellas haría que `drift` abriera el otro almacén, vacío, y el usuario vería desaparecer sus datos.
- Esas cabeceras exigen que todo recurso de otro origen se pida con CORS. La API y el servidor de imágenes lo permiten, y la app no carga nada más de fuera ([0004](0004-offline-on-web.md)).
- **La caché HTTP del navegador no cuenta.** PokéAPI responde con `cache-control: public, max-age=86400` y el cliente HTTP del navegador pide con el modo de caché por defecto, así que en Web el navegador puede responder una petición sin que salga del equipo: actualizar no traería nada nuevo y avisaría que la red llegó estando sin conexión. La base local es la única caché: en Web la app le entrega al repositorio un cliente que se salta la caché HTTP. El paquete de datos lo exige en la documentación del constructor de su cliente; el cliente se arma en el bloque de plataforma, y hasta entonces queda por verificar en Chrome.

## Verificado en Chrome

Prueba desechable del 17 de diciembre de 2026, con Chrome 159 y una app mínima que abre la base, escribe una fila con un binario de 200 KB y descarga un sprite.

| Caso | Resultado |
|---|---|
| Sin cabeceras de aislamiento | Usa IndexedDB. Los datos persisten al recargar |
| Con cabeceras de aislamiento | Usa el sistema de archivos privado del navegador. Los datos persisten |
| Peticiones a la API y al servidor de sprites, con las cabeceras | Funcionan |
| Abrir directamente `/pokemon/25` | Carga y usa el mismo almacén |
| Recargar sin conexión | Funciona, y las respuestas guardadas conservan las cabeceras ([0004](0004-offline-on-web.md)) |
| Build con `--wasm` | Corre, persiste y recarga sin conexión |
| Apertura de la base | 31 de 31 intentos, entre 62 y 367 ms |

Dos cosas que enseñó la prueba:

- Si el worker de la base no carga, la primera consulta se queda esperando sin dar error. Por eso la apertura lleva un tiempo máximo: si se agota, la app arranca con una base en memoria y lo reporta.
- Algunos navegadores embebidos no dejan que un worker haga peticiones, y ahí la base no abre. La verificación manual en Web se hace en Chrome.

## Por verificar durante la construcción

- En Chrome, con el cliente que se salta la caché HTTP: que actualizar haga siempre una petición real, también dentro de las 24 horas que PokéAPI declara, y que sin conexión falle en lugar de responder desde la caché del navegador.
- El mismo comportamiento ya desplegado en Firebase Hosting, en Safari, en Firefox y con varias pestañas abiertas.
- Que los tests con SQLite en memoria corran en el CI de macOS, donde la librería se descarga en el primer build.

## Qué sacrificamos

- Más piezas que un almacén clave-valor: generación de código, dos archivos en Web y cabeceras en el hosting.
- Una vigencia fija en lugar de revalidar con ETag, que en Web no se puede leer.
- Las cabeceras de aislamiento impiden abrir ventanas emergentes de otros orígenes, por ejemplo un inicio de sesión de terceros.

## Qué nos haría cambiar

- Búsqueda o filtros sin conexión: ya son consultas sobre estas tablas.
- Datos que cambian seguido: vigencia más corta por tabla, o empujar cambios desde el servidor al mismo stream.
- Inicio de sesión con ventana emergente en Web: quitar las cabeceras de aislamiento y aceptar IndexedDB.
