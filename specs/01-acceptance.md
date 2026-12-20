# 01. Criterios de aceptación

Cada criterio es verificable y tiene un ID. Los tests nombran el ID que cubren, los commits lo referencian y un script comprueba ese cruce (AC-H5).

- **Origen**: el punto del [enunciado](00-brief.md) que lo exige, o "Propio" si es una decisión nuestra.
- **Prioridad**: *Obligatorio* (lo pide la prueba) o *Importante* (decisión nuestra: hace robusto lo que pide la prueba o lo trata como un proyecto grande). No hay criterios opcionales: todos se construyen, en el orden de [03-plan.md](03-plan.md). El tiempo no es motivo para quitar un criterio (G-P8).

Datos de referencia verificados contra la API el 17 de diciembre de 2026: 1.351 Pokémon; ids del 1 al 1025 y del 10001 al 10326; la respuesta de detalle pesa entre 94 y 500 KB sin comprimir; el sprite pequeño pesa entre 0,6 y 4 KB y el arte oficial entre 118 y 220 KB.

## Listado

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-L1 | Al abrir la app con conexión se muestra la pantalla "Pokédex" con la primera página de 20 Pokémon, obtenida con una sola petición a `GET /pokemon?limit=20&offset=0` | B-1, A-1 | Obligatorio |
| AC-L2 | Cada ítem muestra el nombre con formato legible (`mr-mime` se ve como "Mr Mime"), el número con cuatro dígitos (`#0025`) y su imagen | B-1.1 | Obligatorio |
| AC-L3 | El id de cada Pokémon se obtiene de la URL que trae cada resultado, nunca de su posición en la lista. El ítem `deoxys-attack` muestra `#10001` | B-1.1 | Obligatorio |
| AC-L4 | La imagen del listado se construye a partir del id (`sprites/pokemon/{id}.png`). Pintar una página no hace ninguna petición al endpoint de detalle | A-3 | Obligatorio |
| AC-L5 | Mientras llega la primera página se muestra un esqueleto de carga con la forma del listado | B-1.2 | Obligatorio |
| AC-L6 | **Error.** Si la primera página falla por tiempo agotado, error del servidor o respuesta inesperada, y no hay nada guardado, se muestra un estado de error con el motivo y un botón para reintentar | B-1.2, E-4 | Obligatorio |
| AC-L7 | **Vacío.** Si no hay nada que mostrar porque no hay conexión ni datos guardados (primera apertura sin red), o porque la API devuelve cero resultados, se muestra un estado vacío con explicación y botón para reintentar. AC-L6 y AC-L7 nunca aplican a la vez | B-1.2 | Obligatorio |
| AC-L8 | Al acercarse al final de la lista se pide la página siguiente y se muestra un indicador al pie mientras llega | B-1.3 | Obligatorio |
| AC-L9 | Pedir la página siguiente mientras se espera una página que aún no está guardada no dispara otra petición | E-4 | Importante |
| AC-L10 | Si falla una página que no es la primera, los ítems ya cargados se conservan y al pie aparece el motivo con un botón para reintentar | E-4 | Importante |
| AC-L11 | Cuando la API indica que no hay más páginas, no se piden más y el pie indica el fin de la lista | B-1.3 | Importante |
| AC-L12 | Si la primera página no llena el alto de la pantalla, se siguen pidiendo páginas hasta llenarlo o hasta el fin de la lista | B-5.1 | Importante |
| AC-L13 | Si una imagen no existe o falla, el ítem muestra una imagen de relleno y el resto del ítem sigue funcionando | E-4 | Importante |
| AC-L14 | **Actualizar.** El botón de actualizar, presente en todas las plataformas, y el gesto de deslizar hacia abajo en móvil vuelven a pedir la primera página y marcan como vencidas las demás páginas guardadas. El listado vuelve al inicio con una página a la vista; las demás se revalidan al llegar a ellas | P-4 | Importante |
| AC-L15 | Las filas cuyo detalle ya está guardado se marcan con el color de sus tipos y con una señal que no depende del color, y el encabezado dice cuántos se han abierto. Si el Pokémon tiene dos tipos, el lomo y el número de su fila llevan los colores de los dos, en el orden de PokéAPI. La marca sale de la base local, sin ninguna petición (AC-L4) | E-1, B-3 | Importante |

## Detalle

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-D1 | Seleccionar un ítem abre su detalle con datos de `GET /pokemon/{id}`: nombre, número, arte oficial, tipos, altura en metros, peso en kilogramos, habilidades y las seis estadísticas base | B-2, A-2 | Obligatorio |
| AC-D2 | El detalle tiene estado de carga y estado de error con botón para reintentar | B-1.2, E-4 | Obligatorio |
| AC-D3 | Un id que no existe (la API responde 404) muestra un estado "no encontrado" con un enlace al listado, distinto del error genérico | E-4 | Importante |
| AC-D4 | Cada detalle tiene su propia URL, `/pokemon/{id}`. Abrirla directamente o recargarla muestra ese detalle sin pasar antes por el listado | P-5 | Importante |
| AC-D5 | En el navegador, atrás y adelante recorren los Pokémon visitados. En Android, atrás desde un detalle vuelve al listado; con dos paneles, quita la selección | P-5 | Importante |
| AC-D6 | Las seis estadísticas se muestran en barras, con cada valor escrito y con su total. Un interruptor las cambia a un radar de seis ejes. Un botón de información explica la escala del radar y, mientras está abierto, la marca sobre sus líneas; se cierra al tocar fuera o con Esc | E-1 | Importante |
| AC-D7 | El arte oficial ocupa cerca de la mitad del detalle. El número se muestra siempre desde el primer instante, aunque el resto esté cargando. El nombre y el sprite también, cuando el Pokémon ya se conoce: porque se llegó desde su fila del listado o porque su detalle está guardado. En un enlace directo a un Pokémon nunca guardado aparecen cuando llega el detalle | E-1 | Importante |
| AC-D8 | La habilidad oculta, la que PokéAPI marca con `is_hidden`, lleva junto a su nombre la etiqueta "oculta" ("hidden" en inglés). Se guarda con el detalle, así que también se ve sin conexión | E-1 | Importante |

## Sin conexión y caché

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-O1 | Sin conexión, el listado muestra todas las páginas guardadas antes. Un aviso de "sin conexión, datos guardados" aparece cuando el sistema reporta que no hay red o cuando una petición falla por falta de conexión | B-3 | Obligatorio |
| AC-O2 | Sin conexión, un detalle ya visitado se muestra desde la base de datos local | B-3 | Obligatorio |
| AC-O3 | Sin conexión, un detalle no visitado muestra un estado propio de "sin conexión" con botón para reintentar | B-3, E-4 | Obligatorio |
| AC-O4 | Las imágenes ya vistas se muestran sin conexión en Android, iOS y Chrome | B-3, B-5 | Obligatorio |
| AC-O5 | Dato guardado y vigente: se muestra sin hacer ninguna petición. Vigente significa guardado hace menos de 24 horas | P-4 | Importante |
| AC-O6 | Dato guardado y vencido: se muestra de inmediato y se vuelve a pedir. Si la petición responde, lo remoto reemplaza a lo guardado en la base y, desde ahí, en pantalla. Si falla, queda lo guardado. En el listado esto ocurre página por página: revalidar una página reemplaza solo esa página y no bloquea pedir la siguiente | P-4 | Importante |
| AC-O7 | La base de datos local tiene versión de esquema. Cada versión deja su esquema exportado en el repositorio y un test que comprueba que una base de la versión anterior, o de una desconocida, abre con el esquema nuevo. Lo guardado es una copia de la API: una migración puede vaciarlo, nunca dejar la app sin abrir | P-4 | Importante |
| AC-O8 | Sin conexión, al llegar al final de lo guardado, el pie indica que hace falta conexión para cargar más y ofrece reintentar | B-3, E-4 | Importante |
| AC-O9 | Se guardan solo los campos que la app usa, nunca la respuesta completa de la API. Un detalle guardado ocupa menos de 8 KB | E-1, P-4 | Importante |
| AC-O10 | Al volver la conexión, cada pantalla vuelve a asegurar lo que muestra: se reintenta lo que falló por falta de red, se revalida lo vencido y el aviso de AC-O1 desaparece. Lo vigente no genera peticiones | E-4 | Importante |
| AC-O11 | En Chrome, recargar la pestaña sin conexión vuelve a abrir la app con sus datos guardados | B-3, P-5 | Importante |
| AC-O12 | Las imágenes guardadas tienen un tope de 50 MB. Al superarlo se borran primero las que llevan más tiempo sin usarse | E-1, P-4 | Importante |

## Estado

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-S1 | Los datos y los estados de carga de cada pantalla viven en Cubits. Los widgets no guardan datos de negocio. La única excepción es qué Pokémon está seleccionado, que vive en la URL ([0006](../docs/decisions/0006-navigation-and-layout.md)) | B-4 | Obligatorio |
| AC-S2 | Los Cubits dependen solo del dominio. Importan `package:bloc`, y no importan Flutter ni `flutter_bloc` | P-3 | Obligatorio |

## Multiplataforma y responsive

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-R1 | La app corre en Android, iOS y Chrome con `flutter run`, sin banderas ni variables de entorno. El código generado está versionado, así que no hay pasos de generación antes de correr | B-5, D-2 | Obligatorio |
| AC-R2 | Con menos de 840 px de ancho, el listado ocupa toda la pantalla y el detalle se abre como pantalla aparte | B-5.1 | Obligatorio |
| AC-R3 | Con 840 px de ancho o más, el listado queda a la izquierda y el detalle seleccionado a la derecha, en la misma pantalla. Sin selección, el panel derecho es una portada que invita a elegir un Pokémon y muestra los atajos de teclado | B-5.1 | Obligatorio |
| AC-R4 | Girar el dispositivo o cambiar el ancho de la ventana no produce desbordes, conserva los ítems cargados y el Pokémon seleccionado, y deja a la vista el mismo primer ítem que se estaba viendo | B-5.2 | Obligatorio |
| AC-R5 | En Web y escritorio se puede recorrer el listado y abrir un detalle solo con el teclado (Tab y Enter), con el foco siempre visible. Enter lleva el foco al detalle y Esc lo devuelve al listado | P-5 | Importante |
| AC-R6 | En Web y escritorio los ítems reaccionan al pasar el puntero, el cursor cambia sobre lo que se puede pulsar y la barra de desplazamiento es visible | P-5 | Importante |
| AC-R7 | El título de la pestaña del navegador refleja la pantalla: "Pokédex" o el nombre del Pokémon | P-5 | Importante |
| AC-R8 | Los elementos pulsables miden al menos 48 por 48 px en todos los tamaños y orientaciones, y se ven de ese tamaño: no hay botones pequeños con un área invisible alrededor. Ningún texto baja de 12 px, ni de 11 en el modo compacto horizontal. Cada ítem expone nombre y número a los lectores de pantalla, el contraste del texto cumple el nivel AA y la interfaz no se desborda con el texto del sistema al 200 %: a partir de 150 % el número pasa encima del nombre y, si el nombre no cabe, se usa un solo panel | E-1 | Importante |
| AC-R9 | Los estados de error, vacío y sin conexión, y el regreso de la conexión, se anuncian a los lectores de pantalla | E-1 | Importante |
| AC-R10 | Con dos paneles, el detalle que se abre con el puntero se anuncia una sola vez a los lectores de pantalla, con su nombre y su número, sin interrumpir lo que estén leyendo: el foco se queda en el listado | E-1 | Importante |

## Apariencia

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-U1 | La app tiene tema claro y tema oscuro y sigue el del sistema | E-1 | Importante |
| AC-U2 | La app tiene nombre e ícono propios en Android, iOS y Web, incluidos el ícono de la pestaña y el manifiesto web, y una pantalla de arranque coherente con el tema | E-1, B-5 | Importante |
| AC-U3 | Cada estado de error, vacío, sin conexión y no encontrado tiene un motivo visual propio, además del texto que dice qué pasó y qué hacer | E-1 | Importante |
| AC-U4 | El único color de la interfaz es el del tipo. El texto sobre un color de tipo usa el color de texto de ese tipo y cumple contraste de 4,5 a 1 en los 18 tipos, en claro y en oscuro | E-1 | Importante |

## Movimiento

Detalle en la [decisión 0010](../docs/decisions/0010-motion.md).

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-M1 | Abrir un detalle conserva la continuidad: el sprite de la fila vuela hasta el lugar del arte y el arte oficial aparece encima. En una columna, al volver vuela de regreso | E-1 | Importante |
| AC-M2 | Al cargar un detalle, el color de sus tipos inunda el campo desde el punto tocado, y las estadísticas se dibujan mientras sus números cuentan hasta el valor | E-1 | Importante |
| AC-M3 | Las filas del primer pantallazo entran escalonadas. Las que aparecen al desplazar o al paginar no hacen esperar: lo que ya estaba a la vista no se vuelve a animar | E-1 | Importante |
| AC-M4 | Toda duración y toda curva salen de los tokens de movimiento. Ninguna secuencia dura más de 900 ms ni se repite, salvo los indicadores de carga. Toda animación se puede interrumpir y ninguna retrasa la respuesta a un toque | E-1 | Importante |
| AC-M5 | Con el movimiento reducido del sistema, en Android, iOS y Web, cada momento se reemplaza por un fundido de 150 ms o aparece en reposo: sin vuelo, inundación, escalonado ni resortes | E-1 | Importante |
| AC-M6 | En modo profile, al recorrer tres páginas, abrir y cerrar un detalle cinco veces y cambiar la selección diez veces, construir y pintar tardan 8 ms o menos en el percentil 90 y no se pierde ningún cuadro durante el vuelo. Medido en un Android de gama baja y en Chrome | E-1 | Importante |
| AC-M7 | En móvil hay respuesta háptica al tocar una fila, al armar el gesto de actualizar y cuando un reintento falla | E-1 | Importante |

## Idioma

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-I1 | La interfaz se muestra en español o en inglés según el idioma del sistema, con inglés como respaldo. Ningún texto visible está escrito dentro de un widget | Propio | Importante |
| AC-I2 | Los tipos y las seis estadísticas base se muestran traducidos. Los nombres de Pokémon y de habilidades se muestran como los entrega la API, con formato legible | Propio | Importante |

## Red y errores

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-N1 | Toda petición tiene un tiempo máximo de 10 segundos. Salir de un detalle cancela su petición en curso | E-4 | Importante |
| AC-N2 | Los fallos se clasifican en sin conexión, tiempo agotado, no encontrado, error del servidor y respuesta inesperada, y cada uno tiene su propio mensaje. En Web el navegador no informa por qué falló una petición sin respuesta, así que se clasifica como sin conexión | E-4 | Importante |
| AC-N3 | El build de release de Android puede hacer peticiones de red | B-5 | Obligatorio |
| AC-N4 | Lo que el sistema reporta sobre la conexión solo sirve para mostrar el aviso de AC-O1 y para disparar el reintento de AC-O10. Nunca impide intentar una petición: el resultado de la petición es lo que manda | E-4 | Importante |
| AC-N5 | Los errores no controlados de Flutter, de la plataforma y de los Cubits llegan a un único punto de reporte. Hoy escribe en consola; es el lugar donde se conectaría un servicio de reporte | E-4 | Importante |

## Entregable y calidad

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-E1 | El repositorio está en GitHub y su README, en español, explica cómo correr la app en móvil y en Web | D-1, D-2 | Obligatorio |
| AC-E2 | El README responde las nueve preguntas P-1 a P-9, cada una con enlace al archivo del repositorio que la respalda | P-1 a P-9 | Obligatorio |
| AC-E3 | Un solo comando verifica formato, análisis, lints, código generado al día, tests, cobertura y trazabilidad, y es el mismo que corre CI, en Linux. Los golden tests corren dentro de ese comando solo en macOS: en el equipo de desarrollo y, en CI, en un flujo aparte que corre cuando un pull request puede cambiar una imagen | P-6, P-7 | Importante |
| AC-E4 | Hay tests de datos, de Cubits, de widgets, de accesibilidad, de arquitectura, golden y de punta a punta, según los niveles de la [decisión 0007](../docs/decisions/0007-toolchain-and-testing.md) | P-7 | Importante |
| AC-E5 | Los commits son pequeños, siguen Conventional Commits, están en inglés y no llevan líneas de coautoría | P-8 | Obligatorio |
| AC-E6 | Hay un demo web público en Firebase Hosting, enlazado al inicio del README, donde recargar una URL de detalle funciona | Propio | Importante |
| AC-E7 | Cada componente y cada estado de cada pantalla se puede ver en el Widget Previewer de Flutter sin reproducir el flujo | Propio | Importante |
| AC-E8 | El README reporta el resultado de mutation testing sobre el paquete de datos y los Cubits | Propio | Importante |
| AC-E9 | El README enlaza un video corto que muestra la app funcionando sin conexión | Propio | Importante |
| AC-E10 | Un flujo de punta a punta corre automatizado contra una API falsa, dentro de CI, en Chrome, en un simulador de iOS y en un emulador de Android: abrir, paginar, abrir un detalle, volver, quedar sin conexión y seguir viendo lo guardado | P-7 | Importante |
| AC-E11 | CI exige cobertura mínima: 100 % en `pokedex_domain` y `pokedex_data`, 90 % en la app y en `app_ui`, y ningún archivo por debajo de 80 %. No cuentan el código generado ni los archivos que solo declaran, como las tablas de la base. Las vistas previas sí cuentan: los tests las dibujan todas, en los dos temas. El código que solo compila para Web (`*_web.dart`) no tiene cobertura medida, porque Chrome no la da: en su lugar cada uno de esos archivos tiene un test de navegador que lo importa (`*_web_test.dart`), y `tool/check.sh` corre esos tests en Chrome y falla sin ellos o sin Chrome | P-7 | Importante |
| AC-E12 | Entrega continua: cada cambio en `main` despliega el demo web, cada pull request publica una vista previa y cada etiqueta de versión adjunta un APK de Android a una release de GitHub | Propio | Importante |
| AC-E13 | El trabajo entra a `main` por pull requests pequeños con CI en verde. Cada uno cita los criterios que cubre | P-8 | Importante |

## Harness de IA

Lo que el repositorio trae para que un agente trabaje bien en él y para que su trabajo se pueda verificar. Detalle en la [decisión 0008](../docs/decisions/0008-ai-harness.md).

| ID | Criterio | Origen | Prioridad |
|---|---|---|---|
| AC-H1 | `AGENTS.md` en la raíz, corto y escrito a mano, dice qué es el proyecto, dónde está la especificación, qué comandos usar y cuándo algo está terminado. `CLAUDE.md` lo importa. Cualquier agente arranca con el mismo contexto | Propio | Importante |
| AC-H2 | El repositorio trae skills para las tareas que se repiten: añadir un criterio con su test, añadir un modelo de API, cambiar el esquema de la base, actualizar los golden y cerrar un bloque de trabajo | Propio | Importante |
| AC-H3 | Hooks del repositorio: tras editar un archivo Dart se formatea; los archivos generados y las imágenes golden no se pueden editar a mano; al cerrar un turno corre la verificación rápida, que es formato y análisis, y si falla el agente la recibe una vez para corregirla | Propio | Importante |
| AC-H4 | Un agente revisor definido en el repositorio revisa cada bloque contra los criterios y las reglas, sin haber escrito el código. Además de leer, siembra violaciones en una copia para comprobar que cada verificación falla cuando debe | Propio | Importante |
| AC-H5 | Un script cruza los criterios de este archivo con los tests que los nombran. Falla si un test nombra un criterio que no existe, o si a un criterio le falta evidencia en un bloque ya cerrado. La evidencia de un bloque es un test que vive donde viven los tests de ese bloque, o una fila de la lista de verificación manual; un test de otro lugar que nombre el criterio no cuenta para él. En los bloques abiertos sale como pendiente. Una fila de la lista manual que nadie ha comprobado se muestra siempre como pendiente de verificación manual, y con la opción estricta, que se usa antes de etiquetar una versión, hace fallar el script. Una fila pospuesta, que Jorge decidió dejar para después, no lo hace fallar mientras los pendientes del README nombren su criterio; si no lo nombran, falla siempre. Genera la matriz de trazabilidad | Propio | Importante |
| AC-H6 | El servidor MCP oficial de Dart y Flutter está configurado en el repositorio | Propio | Importante |
| AC-H7 | `ai/notes.md` cuenta qué se delegó a agentes, qué se decidió a mano y qué se les corrigió. No se publican transcripciones | Propio | Importante |
| AC-H8 | Cada pull request recibe una revisión automática de un agente en CI. Si el secreto que necesita no está configurado, el paso se omite y no bloquea la integración | Propio | Importante |

## Fuera de alcance

Ninguna de estas exclusiones es por tiempo. Van a la respuesta P-9 con cómo se harían.

| Qué | Por qué queda fuera |
|---|---|
| Búsqueda, filtros, favoritos y cadena de evolución | Son funciones de producto que la prueba no pide. Mantener pequeño el alcance de producto es una decisión (A#19) |
| Nombres de habilidades traducidos | Piden un endpoint por cada habilidad, fuera de los dos que fija el enunciado (A-1, A-2) |
| Revalidación con ETag | La API responde 304 a peticiones condicionales, pero no expone la cabecera `ETag` al navegador, así que en Web no se puede leer. Verificado el 17 de diciembre de 2026 |
| Un servicio externo de analítica o de reporte de errores | No hay preguntas de producto que responder ni usuarios reales. Queda el punto único de reporte (AC-N5) |
| Publicación en tiendas | Pide cuentas de pago y revisión de las tiendas. El APK de AC-E12 cubre probar en Android |
| Casos de uso | Hoy cada uno solo reenviaría la llamada al repositorio. Aparecen cuando una lógica se repite en dos Cubits ([0001](../docs/decisions/0001-architecture.md)) |
| Entornos y sabores | Hay un solo entorno, y añadirlos rompería AC-R1 |
