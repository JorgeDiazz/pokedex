# 0004. Imágenes y arranque sin conexión en Web

## Contexto

Las imágenes ya vistas deben mostrarse sin conexión también en Chrome (AC-O4), y recargar la pestaña sin red debe volver a abrir la app con sus datos (AC-O11).

Verificado el 17 de diciembre de 2026:

- GitHub sirve los sprites con una vigencia de caché de 5 minutos, así que el navegador no los conserva para uso sin conexión.
- `cached_network_image`, el paquete de terceros más usado para esto, no guarda nada en Web.
- Flutter ya no genera un service worker útil: el archivo que produce el build de la 3.50.3 solo se desregistra. La documentación oficial indica escribir uno propio.
- El build acepta `--web-content-hash`, nuevo en la 3.50, que produce un `precache_manifest.json` con la lista de archivos del build, su tamaño y su huella. Comprobado con un build de prueba: lista todo, incluidas las cinco variantes del motor gráfico, que suman 36 MB y no llevan huella en el nombre.
- El motor gráfico de Web se descarga por defecto de un CDN de Google. Con `--no-web-resources-cdn` viaja en el build, junto con una fuente Roboto de respaldo.
- El código generado conserva la dirección del servidor de fuentes de Google, que Flutter usa cuando falta un carácter en las fuentes empaquetadas.
- La API y el servidor de sprites permiten peticiones desde cualquier origen.

## Imágenes: opciones

1. `cached_network_image`: sin caché en Web.
2. `cached_network_image_ce`, una bifurcación de la comunidad que guarda en IndexedDB: depende de un paquete no oficial.
3. Caché HTTP del navegador: dura 5 minutos.
4. Guardar los bytes en nuestra propia base de datos y pintarlos desde memoria.

## Imágenes: decisión

Opción 4. El repositorio descarga la imagen, guarda los bytes en la base ([0003](0003-cache-policy.md)) y los entrega. Se comporta igual en las tres plataformas, se prueba sin red y hace deterministas los golden tests.

Las pantallas no piden bytes. Usan un proveedor de imágenes de Flutter que `lib/app/` construye sobre el repositorio y entrega a las features. Los componentes de `app_ui` reciben ese proveedor ya armado, así que siguen sin conocer el dominio (G-A6), y ninguna pantalla toca el cliente HTTP ni la base (G-A5). El total guardado tiene un tope con expulsión de las menos usadas (AC-O12).

## Arranque sin conexión: opciones

1. Sin service worker: la app sigue funcionando sin red mientras la pestaña esté abierta, pero no sobrevive a una recarga.
2. Un service worker propio y pequeño, alimentado por el `precache_manifest.json` del build.
3. Workbox u otra herramienta que lo genere.

## Arranque sin conexión: decisión

- Opción 2: `tool/service_worker.js`. `tool/service_worker.dart` lo escribe en el build como `service_worker.js`, con la lista de archivos que trae el `precache_manifest.json`, y los dos flujos que compilan Web lo corren justo después del build. Sus reglas:
  - **Al instalarse guarda lo que la app necesita para arrancar en cualquier navegador**: `index.html`, el arranque, los recursos con sus fuentes, el manifiesto, los íconos y los dos archivos de la base de datos. En el build del 19 de diciembre son 23 archivos y 1,5 MB.
  - **Lo demás lo guarda la primera vez que se pide**: el motor gráfico y la app compilada, de los que cada navegador carga una variante (Chrome, `skwasm` y `main.dart.wasm`; con WebAssembly pero sin los decodificadores de Chrome, `skwasm_heavy`; sin WebAssembly, `canvaskit` o el de Chromium, y `main.dart.js`), y las licencias, que ninguna pantalla muestra. Las variantes `wimp` y `webparagraph` solo se cargan con opciones que la app no usa.
  - **Primera visita.** La página carga el motor y la app compilada antes de que el service worker la controle, así que él no ve esas peticiones. Tras el primer frame, la página registra el service worker y le manda la lista de lo que cargó; él guarda lo que sea del build y, cuando lo tiene todo, deja en la caché una marca de que el arranque de este navegador está guardado. La página la manda en cada visita. Los dos archivos de la base se guardan al instalar y no cuando se piden: todo navegador los usa, y `sqlite3.wasm` lo pide el worker de la base, una petición que no está en la lista de la página.
  - **Qué responde.** Solo peticiones GET dentro de su carpeta. Todo archivo del build se sirve primero desde la caché, con las cabeceras con que llegó, y solo se guarda una respuesta correcta: un 404 o un 503 nunca quedan guardados. Una navegación a una ruta sin extensión, como `/pokemon/25`, se responde con el `index.html` guardado, igual que la reescritura de Hosting, pero solo con la marca del arranque: sin ella va a la red, y sin red el navegador muestra su propia página en lugar de una app sin su motor. Una navegación con extensión va a la red, y una petición que no es una navegación nunca recibe el `index.html`. Nada más pasa por la caché: ni las peticiones de otros orígenes, como la API y los sprites, que pide la app y guarda la base local ([0003](0003-cache-policy.md)), ni un archivo que no sea del build.
  - **Un build nuevo.** La caché se llama `pokedex-` más una huella de los archivos del build, con su ruta y su huella del manifiesto, del propio service worker y de `firebase.json`: la caché guarda cada archivo con las cabeceras con que llegó, así que un cambio solo de cabeceras también es un build nuevo. El de un build nuevo se instala con su propia caché y espera: toma el control solo cuando ninguna pestaña corre el anterior, así una página nunca mezcla archivos de dos builds. Al tomarlo borra las cachés de los builds anteriores. Al instalarse también pide las variantes del motor y de la app compilada que el navegador usó con el build anterior, reconocidas por su nombre sin la huella, y hereda la marca del arranque si el anterior la tenía: el build nuevo abre sin conexión aunque ninguna página suya haya corrido todavía.
  - **Registro.** El arranque de `web/flutter_bootstrap.js` llama al cargador de Flutter sin `serviceWorkerSettings`: el service worker de Flutter solo se desregistra, y en el mismo alcance se llevaría el de la app. Flutter copia el arranque al build sin leerlo, así que `tool/check.sh` comprueba con Node.js su sintaxis y la de la plantilla del service worker (G-P12), y un test en Chrome lo corre y comprueba que registra el service worker y le manda la lista. Que ninguna caché guarde una respuesta de otro origen lo prueba un servidor fuera del navegador que responde como PokéAPI, con éxito y con CORS.
- El build de Web se hace siempre con `--no-web-resources-cdn` y `--web-content-hash`, para que el motor gráfico viaje con la app y no dependa de un tercero en tiempo de ejecución.
- Las dos fuentes de la app, Big Shoulders Display y Recursive ([0009](0009-visual-design.md)), se empaquetan como recursos, recortadas a lo que el diseño usa. No se usa `google_fonts`, que por defecto la descarga en tiempo de ejecución.
- El demo se publica en Firebase Hosting con reescritura a `index.html` de las rutas sin extensión: así recargar una URL de detalle funciona, y un archivo que ya no existe es un 404 y no la app. Lleva las cabeceras de aislamiento que pide la base de datos (0003), en todas las rutas y desde el primer despliegue.
- Se intenta el build con `--wasm`, que en Chrome corre más rápido y en otros navegadores cae a JavaScript solo.

## Verificado en Chrome

19 de diciembre de 2026, en Chrome 159 sin interfaz, sobre el emulador de Firebase Hosting con `firebase.json`, con el build de release con `--wasm`, `--no-web-resources-cdn` y `--web-content-hash` y el service worker del generador. En la base de este bloque las rutas todavía muestran una página provisional, así que la prueba conectó el listado y el detalle a las rutas en una copia local que no se sube. Sin red quiere decir el emulador detenido y Chrome sin red en la página y en el service worker.

| Caso | Resultado |
|---|---|
| Primera visita con red | El service worker se instala, guarda los 23 archivos del arranque y, con el aviso de la página, `skwasm.js`, `skwasm.wasm`, `main.dart.mjs` y `main.dart.wasm`: 27 archivos |
| Recargar `/` sin red | Abre con el listado guardado, sus sprites y el aviso de sin conexión. Todo lo del origen llega del service worker, y la página sigue aislada entre orígenes: las respuestas guardadas conservan sus cabeceras |
| Abrir `/pokemon/25` sin red | Abre el detalle guardado de Pikachu, con su imagen |
| PokéAPI y los sprites | Con red, ninguna de sus 15 respuestas la dio el service worker. Sin red, una petición a la API falla en la red. Ninguna caché guarda una URL de otro origen |
| Un build nuevo | Al recargar con red se instala y espera, con su caché de 27 archivos, que incluye las variantes del build anterior, mientras la pestaña sigue en el anterior. Al cerrarla y abrir otra visita, ya sin red, toma el control, abre la app nueva y borra la caché anterior |
| Tamaño de la primera visita | Sin service worker, 3,15 MB del origen: 2,76 la página y 0,39 los workers. Con él, 2,12 MB más. De ellos 2 MB son archivos que la página ya tenía (el motor que vuelve a pedir el aviso y los dos de la base): el emulador no responde a las peticiones condicionales y los manda enteros. Lo que el arranque no había pedido son unos 0,1 MB |
| Servidores externos | La app no pide nada fuera de su origen, PokéAPI y el servidor de sprites: ninguna fuente |
| Sin red en las herramientas de Chrome | La señal de conexión del navegador pasa a sin red y el aviso de AC-O1 aparece sin que falle ninguna petición |
| `--wasm` | Chrome corre `main.dart.wasm` con `skwasm`, y la base abre y guarda |

Tras la revisión del bloque, con la marca del arranque, se repitió sobre el emulador: la primera visita deja 28 archivos, la marca incluida, y sin red `/` y `/pokemon/25` vuelven a abrir con lo guardado, aisladas entre orígenes y sin ninguna URL de otro origen en la caché.

Con las herramientas de Chrome conectadas a los workers de la página, una recarga deja la base esperando 30 segundos y la app cae a la base en memoria: el depurador mantiene vivo el worker anterior de la base, que conserva su candado. Sin conectarlas, la recarga abre enseguida. Lo tiene que saber cualquier prueba automática de una recarga.

## Por verificar durante la construcción

- Sobre Firebase Hosting real, donde el sitio sí revalida por ETag: cuánto suma de verdad la primera visita. Que la app recarga sin conexión ya se comprobó ahí el 19 de diciembre, en Chrome: es el video del README (AC-E9).
- Varias pestañas abiertas a la vez.
- Safari y Firefox, que cargan otras variantes del motor, no se comprueban en esta entrega, por decisión de Jorge: quedan en los pendientes del README.

## Qué sacrificamos

- Las imágenes ocupan espacio en nuestra base y no aprovechan la caché del navegador.
- Un service worker escrito a mano es código propio que mantener, y un error en él puede dejar sirviendo una versión vieja.
- Un despliegue se ve cuando ninguna pestaña corre el build anterior: recargar la única pestaña abierta no basta, hay que cerrarla o abrir otra visita.
- La primera visita descarga además lo que el arranque no pidió y vuelve a pedir lo que la página cargó antes de que el service worker la controlara.

## Qué nos haría cambiar

- Un service worker con más reglas, por ejemplo sincronización en segundo plano: generarlo con Workbox.
