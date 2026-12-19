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

- Opción 2. Al instalarse, el service worker guarda el arranque de la app según el manifiesto del build: `index.html`, los archivos de entrada y los recursos. El motor gráfico y los dos archivos de la base de datos se guardan la primera vez que el navegador los pide, para no descargar 36 MB de variantes que ese navegador no usa. En la primera visita esos archivos se piden antes de que el service worker controle la página, así que la página le avisa cuáles cargó y él los guarda. Comprobado: con ese aviso basta una visita para poder recargar sin conexión; sin él hacían falta dos. Todo se sirve primero desde la caché, con las cabeceras con que llegó. Cualquier navegación, por ejemplo abrir `/pokemon/25`, se responde con el `index.html` guardado. El manifiesto no trae una huella del build completo, así que el nombre de la caché sale de una huella del propio manifiesto, calculada al construir: un despliegue nuevo la reemplaza.
- El build de Web se hace siempre con `--no-web-resources-cdn` y `--web-content-hash`, para que el motor gráfico viaje con la app y no dependa de un tercero en tiempo de ejecución.
- Las dos fuentes de la app, Big Shoulders Display y Recursive ([0009](0009-visual-design.md)), se empaquetan como recursos, recortadas a lo que el diseño usa. No se usa `google_fonts`, que por defecto la descarga en tiempo de ejecución.
- El demo se publica en Firebase Hosting con reescritura a `index.html` de las rutas sin extensión: así recargar una URL de detalle funciona, y un archivo que ya no existe es un 404 y no la app. Lleva las cabeceras de aislamiento que pide la base de datos (0003), en todas las rutas y desde el primer despliegue.
- Se intenta el build con `--wasm`, que en Chrome corre más rápido y en otros navegadores cae a JavaScript solo.

## Por verificar durante la construcción

- Que la app en ejecución no pida fuentes ni otros recursos a servidores externos: ningún texto de la interfaz debe usar un carácter que falte en la fuente empaquetada. Se revisa en la pestaña de red de Chrome.
- Lo ya comprobado en Chrome en local ([0003](0003-cache-policy.md)), repetido sobre Firebase Hosting: el manifiesto incluye los dos archivos de la base de datos, las cabeceras de aislamiento no bloquean la API ni los sprites, y la app recarga sin conexión.
- Que el modo sin conexión de las herramientas de Chrome se refleje en la señal de conexión del sistema. Si no, el aviso de AC-O1 aparece solo cuando falla una petición.
- Que el build con `--wasm` corra con todas las dependencias. Si alguna falla, se publica el build de JavaScript y se anota cuál fue.

## Qué sacrificamos

- Las imágenes ocupan espacio en nuestra base y no aprovechan la caché del navegador.
- Un service worker escrito a mano es código propio que mantener, y un error en él puede dejar sirviendo una versión vieja.

## Qué nos haría cambiar

- Un service worker con más reglas, por ejemplo sincronización en segundo plano: generarlo con Workbox.
