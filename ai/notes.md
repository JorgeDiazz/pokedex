# Notas sobre el uso de IA

Este proyecto se construyó con agentes de IA. Aquí queda qué les delegué, qué decidí yo y qué les corregí. Son notas curadas: no se publican transcripciones.

## Cómo trabajo con el agente

- **Contexto.** El agente no arranca de un prompt, arranca de una [especificación](../specs/): el enunciado resumido con un ID por requisito, criterios de aceptación verificables, reglas del proyecto y una decisión escrita por cada elección técnica.
- **Tareas.** El trabajo va en [bloques](../specs/03-plan.md). Cada bloque es una rama y un pull request, y dice qué criterios cubre.
- **Revisión.** Un segundo agente, que no escribió el código, compara cada bloque con los criterios y las reglas. Yo reviso el pull request.
- **Errores.** No dependo de leer cada línea. Un solo comando verifica formato, análisis, tests, cobertura, arquitectura y que cada criterio tenga su test. Un error que el agente repite se convierte en una regla o en una comprobación.

El detalle está en la [decisión 0008](../docs/decisions/0008-ai-harness.md).

## Registro

### Preparación, 17 de diciembre de 2026

**Delegué**

- Resumir el enunciado y redactar la especificación.
- Comprobar la API con peticiones reales: tamaños, cabeceras de caché, permisos de origen y fin de la paginación.
- Comprobar el build web en un proyecto desechable: qué service worker genera Flutter y de dónde carga el motor gráfico.
- Verificar versiones y compatibilidad de los paquetes en pub.dev.
- Una revisión de la especificación hecha por otro agente, con el encargo de leerla como quien tiene que construirla sin poder preguntar.

**Decidí yo**

- Arquitectura con dominio explícito, en lugar de la primera propuesta en tres paquetes.
- Flutter 3.50.3, demo en Firebase Hosting, interfaz en español e inglés.
- Construir con prácticas de proyecto grande aunque la app sea pequeña.
- Que el tiempo no fuera motivo para recortar.
- Que el harness de IA fuera un entregable con su propio bloque.
- Documentar cada decisión el mismo día.
- La dirección visual, eligiendo entre tres prototipos interactivos después de descartar un primer diseño demasiado sobrio.

**Corregí**

| Qué hizo el agente | Qué cambié | En qué quedó |
|---|---|---|
| Preguntó cosas que el enunciado ya respondía | Leer el enunciado completo antes de actuar | El resumen con IDs es lo primero que se escribe |
| Dio la arquitectura por cerrada antes de tiempo | Reabrirla y comparar con entregas públicas de la misma prueba | Decisión 0001 |
| Proponía una práctica solo cuando yo la mencionaba | Hacer el barrido completo por adelantado | Cada decisión lista opciones y lo que la haría cambiar |
| Recomendó escribir los modelos a mano por ser solo tres | Generación de código desde el inicio | Decisión 0007 |
| Armó un presupuesto de ocho horas con lista de recortes | Plan de cuatro días sin recortes | Regla G-P8 |
| Dejó el harness como una línea dentro del andamiaje | Bloque, decisión y criterios propios | Decisión 0008 |
| Escribió los cuerpos de los commits como párrafos y nombró ramas con guiones | Le hice usar mi estándar de commits y ramas, y exigirlo en la verificación | Reglas G-P4, G-P10 y G-P11 |
| Dibujó en el prototipo botones de 28 px con un área táctil invisible alrededor | Pedí tamaños reales de 48 px y que se midieran en teléfono | Criterio AC-R8 y regla G-U10 |
| Puso una leyenda fija para la escala del radar que no se entendía | Pedí un botón de información que la explique al tocarlo | Criterio AC-D6 |
| Diseñó una interfaz correcta pero sin impacto | Pedí que llamara la atención desde el primer minuto, con movimiento | Decisiones 0009 y 0010 |

**Cómo se rehízo el diseño**

Siete agentes revisaron el primer diseño en paralelo, cada uno con una especialidad: experiencia de uso, dirección de arte, movimiento, accesibilidad, viabilidad de efectos, recursos de diseño e inspiración visual. Con sus informes, tres agentes construyeron un prototipo interactivo cada uno, con datos reales y movimiento. Elegí usándolos, no leyendo descripciones.

**Cómo se revisó el andamiaje**

El primer bloque de código lo construyó un agente y lo revisó otro que no lo había escrito. El revisor sembró unas treinta violaciones en una copia para ver si las comprobaciones las detectaban. La mayoría sí; tres no: traducciones desactualizadas pasaban, la cobertura no veía un archivo sin tests y el reporte de errores quedaba mudo en release. También encontró un dato personal mío en el proyecto de iOS. Todo se corrigió antes de abrir el pull request.

**Lo que encontró la revisión independiente**

Cuatro huecos en la primera versión de la especificación, todos corregidos antes de construir:

- El aviso de "sin conexión" no podía aparecer con datos vigentes, porque no había petición que fallara.
- Paginar y revalidar una página chocaban.
- Los estados de error y vacío se pisaban.
- El presupuesto de tiempo no cerraba.

**Segunda revisión independiente, sobre la especificación reescrita**

Encontró once puntos más, también corregidos antes de construir. Los que más habrían costado:

- La comprobación de trazabilidad habría dejado CI en rojo durante casi todo el proyecto.
- Un hook podía atrapar al agente en un bucle en mitad de un ciclo de test primero.
- Al contrato del repositorio le faltaban piezas que los Cubits necesitaban.
- En Flutter 3.50 Material vive en otro paquete, algo que el agente que escribió la especificación no sabía. El revisor lo comprobó en el SDK.

### Entrega continua y harness, 18 de diciembre de 2026

**Delegué**

- Construir la entrega continua y el harness, cada bloque a un agente en su propia copia de trabajo y en paralelo.
- Revisar cada bloque con otro agente que no lo escribió. Su encargo: sembrar errores para ver si las comprobaciones fallan, y responder quién puede desplegar al sitio en vivo.

**Decidí yo**

- Mantener mi estándar de test primero: el test que falla va en su propio commit, antes del código.
- No proteger `main` en GitHub por ahora, porque la única cuenta con permiso de escritura es la mía.

**Lo que encontró la revisión de la entrega continua**

- Cualquier pull request habría podido publicar o borrar el sitio en vivo. La identidad de despliegue admitía cualquier corrida del repositorio, y un pull request corre su propia versión de los flujos de CI. Quedó en una identidad que solo admite `main`, con vistas previas publicadas por un flujo que corre con los archivos de `main`.
- Un archivo que faltara se habría respondido con la página principal, guardada en caché por un año.
- Varias comprobaciones seguían en verde cuando debían fallar: con una acción sin fijar a un commit, con un archivo de configuración roto o con las cabeceras ausentes solo en la raíz.

**Lo que encontró la revisión del harness**

- El test de los hooks seguía en verde con la configuración apuntando a otro script: no podía fallar.
- El guardián de archivos generados se saltaba escribiendo la ruta de otra forma.
- El agente que revisa pull requests en CI podía leer fuera del proyecto, con credenciales en el entorno.
- La copia donde el revisor siembra errores podía subir cambios a la copia real.

Sí fallaban como debían doce violaciones sembradas, entre ellas un criterio sin test, un criterio inexistente citado en un test y una regla que concede permisos.

**Corregí**

| Qué hizo el agente | Qué cambié | En qué quedó |
|---|---|---|
| Escribió la regla del test primero sin leer los controles de mi equipo: pedía test y código en el mismo commit | El test que falla va antes, en su propio commit | Regla G-T4 |
| Borró a mano una rama ya integrada de la que dependía otro pull request, y GitHub lo cerró | Lo reabrió y lo apuntó a `main` | Queda como regla de trabajo del agente |
| Dejó que los agentes subieran su rama antes de la revisión, y reordenar los commits obligó a sobrescribirla | Se revisa en local y la rama se sube una sola vez | Bitácora, fila 78 |

### Dominio, 18 de diciembre de 2026

**Delegué**

- Construir el paquete de dominio: entidades, los cinco fallos tipados y los contratos.
- Revisar el contrato con otro agente, con el encargo de leerlo dos veces: como quien tiene que implementar el repositorio y como quien tiene que escribir los Cubits, sin poder preguntar.

**Lo que encontró la revisión del contrato**

- Faltaba el total de la API, que el encabezado del listado necesita.
- Había dos datos de "hay página siguiente" y ninguna regla para el fin de la lista. Con todo guardado de una sesión anterior, una sesión nueva habría terminado tras la primera página.
- Un criterio que no se podía cumplir: mostrar el nombre desde el primer instante en un enlace directo a un Pokémon nunca cargado.
- El test de arquitectura dejaba importar la base de datos y el cliente HTTP en el dominio.

**Decisiones del agente en este bloque**

Las reglas con las que se cerraron esos huecos las decidió el agente y están en la bitácora, filas 85 a 89, y en la decisión 0005.

### CI y trazabilidad, 18 de diciembre de 2026

**Delegué**

- Pasar la verificación de CI a Linux y dejar los golden en macOS.
- Corregir la trazabilidad, y revisar esa corrección con el agente revisor que define el propio repositorio. Fue su primer uso.

**Lo que encontró el primer agente que usó el harness**

- Cualquier test que nombrara un criterio lo marcaba como probado. Los tests del dominio nombran diez criterios de datos y de pantallas por la parte pequeña que le toca a una regla de dominio, y la matriz los daba por cubiertos sin que existiera una pantalla.

**Lo que encontró el revisor del repositorio**

- Las filas de la lista manual contaban por criterio y no por bloque: una comprobación hecha para el bloque 3 daba por verificado el bloque 15.
- Un test normal de pantalla podía cerrar el bloque de los golden, porque comparten carpeta.
- La columna del plan que dice dónde viven los tests no se validaba.
- La verificación reescribía la matriz al encontrarla desactualizada y no corría los pasos siguientes.
- A su propia definición le faltaba decir cómo sembrar un error para que llegue al paso que se quiere probar.

### Entrega continua, segunda revisión, 18 de diciembre de 2026

**Delegué**

- Una segunda revisión independiente, después de corregir la primera, centrada en el flujo que publica las vistas previas y en el script que crea la identidad de despliegue.

**Lo que encontró**

- La identidad admitía cualquier flujo de `main` que pidiera credenciales, no solo los de despliegue.
- El número de pull request aceptaba ceros a la izquierda, y con eso una rama podía crear vistas previas sin límite.
- El script reutilizaba un grupo de identidades genérico y confiaba en todo lo que hubiera dentro.
- Las comprobaciones de los archivos de configuración dejaban pasar un flujo sin permisos declarados.

El diseño sí aguantó veinte artefactos hostiles: la vista previa no ejecuta nada de lo que llega del pull request.

**Decidí yo**

- Reemplazar en GitHub la rama del bloque por su historial corregido, en lugar de publicarlo con otro nombre.

### Primer despliegue, 18 de diciembre de 2026

**Delegué**

- Crear la identidad de despliegue con el script ya revisado dos veces. El agente lo leyó entero, lo corrió primero sin confirmar para ver qué iba a crear y después de verdad, y comprobó en Google y en GitHub lo que quedó.
- Comprobar el sitio publicado: cabeceras, rutas y un archivo que no existe.
- Comprobar que una rama no puede desplegar, con un flujo de prueba desechable al que Google le negó la identidad.

**Decidí yo**

- Dar el permiso para crear esa identidad en mi proyecto de Firebase.

### Datos, 18 de diciembre de 2026

**Delegué**

- Construir el cliente de PokéAPI, la base de datos local y el repositorio, a partir del contrato del dominio y sin poder cambiarlo.
- Dos revisiones independientes. La primera contrastó el código frase por frase con el contrato y sembró 33 mutaciones; la segunda revisó las correcciones y siguió al pie de la letra las dos skills que deja el bloque.

**Lo que encontraron**

- Ningún comportamiento incorrecto, pero sí tests que pasaban con el código roto: quitar la señal de cancelación dejaba todos en verde, solo veinte segundos más lentos.
- En Web, el navegador podía responder un "actualizar" desde su propia caché sin tocar la red.
- Las fechas con precisión de un segundo descolocaban el total cuando dos escrituras caían en el mismo segundo.
- Un detalle que llegaba con otro id se guardaba bajo ese id.
- Nada comparaba el esquema exportado con el código.
- La skill de añadir un modelo de API, seguida al pie de la letra, dejaba todo en verde mientras la base descartaba el campo nuevo.

**Cambio de contrato que salió de las revisiones de los Cubits**

Cada resultado de red dice ahora cuándo empezó su petición. Está en la bitácora, fila 106.

### Cubits, 18 de diciembre de 2026

**Delegué**

- Construir los tres Cubits, el del listado, el del detalle y el del aviso de conexión, a partir del contrato del dominio y en paralelo con el bloque de datos.
- Tres revisiones independientes y una reverificación. A cada revisor le pedí las secuencias de eventos que dejaran la pantalla atascada, y que sembrara mutaciones para ver qué tests las detectaban.

**Lo que encontró cada revisión**

- La primera, dos errores que los tests no veían: una reconexión que llegaba durante una petición se perdía, y se pedía una página antes de mostrar la anterior o más allá del final. Dos tests comprobaban el comportamiento equivocado como si fuera el correcto.
- La segunda, más secuencias con el aviso de "sin conexión" atascado. Todas tenían la misma causa, y en lugar de corregir cada una cambió el contrato: cada resultado de red dice cuándo empezó su petición.
- La tercera, dos casos de borde del rediseño: un "cargar más" que se perdía durante la pasada que reasegura las páginas, y peticiones que seguían después de cerrar.

**Decisiones del agente en este bloque**

Las reglas del Cubit del listado, que las operaciones corran de una en una y cuándo se repite una, las decidió el agente tras la segunda revisión. Están en la bitácora, filas 107 a 111, y en la decisión 0005.

### Sistema de diseño, 19 de diciembre de 2026

**Delegué**

- Traducir el prototipo aprobado a tokens, temas y unos treinta componentes de `app_ui`, mirando cada componente junto al prototipo antes de darlo por terminado.
- Recortar las dos tipografías y dejar escrito cómo reproducir el recorte.
- Dos rondas de revisión con el agente revisor que define el propio repositorio. Fue su primer uso como agente nativo.

**Decidí yo**

- Autorizar la descarga de las dos tipografías.
- Que los botones de solo ícono se vean de 48 px, aunque el prototipo que aprobé tenía una marca más pequeña.

**Lo que encontró la revisión**

- Los tests de contraste de los componentes no podían fallar: solo usaban el tema claro.
- Duraciones, curvas y medidas escritas a mano en los componentes, sin nada que lo impidiera.
- Los tamaños táctiles se medían sobre el área del toque y no sobre lo que se ve.
- El test de las tipografías comparaba con una lista de caracteres y no con la fuente.

Al medir con las tipografías reales salieron dos errores más: el botón de información se encogía a 41 px con el texto al 200 %, y la portada se desbordaba.

### Pantallas, 19 de diciembre de 2026

**Delegué**

- Construir el listado y el detalle con todos sus estados a partir de los Cubits y de los componentes del sistema de diseño, mirando cada estado junto al prototipo en claro y oscuro, en teléfono y en ancho.
- Una revisión y una reverificación con el agente revisor del repositorio.

**Lo que encontró la revisión**

- El historial dejaba en rojo la cobertura en cinco commits de código, porque los tests de dos archivos habían llegado después dentro de un commit de fijación.
- El tamaño táctil solo se comprobaba en dos pantallas: en el pie y en los estados del detalle sobrevivían botones de 36 px.
- Las barras del esqueleto de carga del detalle se dibujaban con ancho cero.
- Las imágenes que no existen se volvían a pedir cada vez que volvía la red.

**Lo que el diseño mostraba y el contrato no traía**

La marca de dos tipos en la fila y la etiqueta de habilidad oculta. Ningún criterio de aceptación las nombraba, así que ni la revisión del contrato ni la de las pantallas lo podían exigir: lo encontró el agente al comparar con el prototipo. Lección para la próxima especificación: lo que muestra el prototipo aprobado tiene que estar en los criterios.

### Plataforma y composición, 19 de diciembre de 2026

**Delegué**

- Armar las dependencias reales de la app y verlas funcionando: en Chrome con una build de producción y las cabeceras de Hosting, y en un emulador de Android con un reinicio en modo avión.
- Una revisión y dos reverificaciones con el agente revisor del repositorio.

**Lo que encontró la revisión**

- El paso que corría los tests en Chrome se saltaba en silencio si el test estaba marcado de otra forma, o si se saltaba un test.
- Los archivos solo para Web quedaban fuera de la cobertura sin exigir ningún test.
- Nada impedía que código solo para móvil llegara a la build web.
- El ícono propio no estaba protegido: los de la plantilla de Flutter pasaban.
- Si el almacenamiento no abría, la app funcionaba sin guardar nada y nadie se enteraba.

**Lo que no se comprobó**

iOS en el simulador: compila, pero el permiso para usar el simulador no se dio mientras el agente trabajaba.

### Datos que muestra el diseño, 19 de diciembre de 2026

**Delegué**

- Añadir a los criterios, al dominio, a los datos y a las pantallas los dos datos que el prototipo mostraba y el contrato no traía, con una migración real de la base, usando las tres skills del proyecto.
- Una revisión y dos reverificaciones.

**Lo que encontró la revisión**

- Una migración cortada a medias dejaba la base inservible para siempre.
- Los tests del bloque eran prestados de otros bloques, y la matriz no lo notaba.
- La comprobación de que nada tape el arte no veía lo que se pinta encima.
- Las skills de datos tenían pasos que no funcionaban al seguirlas al pie de la letra.

**De paso**

Apareció un test inestable que ya estaba en `main`: fallaba con dos órdenes concretos de los tests. La causa era el tema, que se construía una sola vez.

### Web sin conexión, 19 de diciembre de 2026

**Delegué**

- Construir un service worker propio y verlo funcionar en Chrome: primera visita con red, recarga sin red de la raíz y de un detalle, y la llegada de una versión nueva.
- Una revisión y dos reverificaciones.

**Lo que encontró la revisión**

- El test de la regla más importante del bloque, no guardar nunca datos de la API, no podía fallar, y le costó dos rondas quedar bien hecho.
- Nada comprobaba el script de arranque: un error de sintaxis dejaba el sitio en blanco con la build en verde.
- Una primera visita cortada a medias dejaba una página en blanco sin red.

**Un incidente**

Al levantar el emulador de Hosting, un revisor hizo sin querer una consulta de solo lectura a mi proyecto de Google Cloud. Google la rechazó y no se cambió nada. Desde entonces los agentes usan un proyecto de prueba local.

### Navegación y dos paneles, 19 de diciembre de 2026

**Delegué**

- Construir las rutas, los dos layouts, el vuelo del sprite y el teclado, y verlo funcionando en Chrome con datos reales.
- Una revisión y dos reverificaciones.

**Lo que encontró la revisión**

- Con dos paneles, Tab saltaba de un panel al otro.
- La barra de desplazamiento no tenía test y tapaba el botón de actualizar.
- La vista previa de la portada se había dejado fuera sin una razón válida.
- Cruzar el ancho durante el vuelo dejaba dos sprites en pantalla.
- Un test del foco nunca había fallado, y otro citaba un criterio equivocado.

**Lo que decidió el agente**

Un criterio nuevo, AC-R10, para el anuncio del detalle a los lectores de pantalla: el comportamiento ya estaba, pero ningún criterio lo pedía.

### Golden de pantallas, 19 de diciembre de 2026

**Delegué**

- Las imágenes golden de cada pantalla y estado en tres tamaños y dos temas, y la skill para actualizarlas.
- Una revisión y dos reverificaciones.

**Lo que encontraron los golden**

Dos errores de diseño en el teléfono apaisado: el interruptor de barras y radar partía las palabras, y la página de dirección no encontrada dejaba su botón fuera de la pantalla.

**Lo que encontró la revisión**

- Tres estados que no se veían en su imagen.
- Un dato de prueba que mostraba a Charizard con un solo tipo.
- Una frase de la skill que afirmaba algo falso sobre lo que detectan las imágenes de CI: el revisor lo comprobó cambiando una letra.

### Punta a punta y calidad, 19 de diciembre de 2026

**Delegué**

- El flujo de punta a punta, su modo en `tool/check.sh` y sus trabajos de CI en las tres plataformas.
- La medida del movimiento en Chrome y en el emulador de Android.
- Mutation testing sobre el dominio, los datos y los Cubits.
- Una revisión y una reverificación.

**Lo que decidió el agente**

Mantener AC-E10 con las tres plataformas en CI, en vez de dejar Android e iOS a mano, por mi regla de no recortar alcance. Chrome bloquea cada pull request, Android corre sin bloquear hasta que su emulador sea estable, e iOS corre después de integrar en `main`.

**Lo que encontró la revisión**

- La rama ya no entraba limpia: los golden se habían integrado mientras tanto.
- El test del movimiento tocaba filas que no estaban en pantalla, y en una ventana pequeña fallaba antes de medir.
- Con el mínimo de 95 %, mutation testing pasaba con un mutante vivo de verdad.
- La razón para excluir los datos de las vistas previas era falsa: decía que los golden detectaban sus cambios.
- El script de mutation testing no tenía test y había entrado sin el commit de su test.

**Lo que quedó abierto**

En Chrome, tres de siete corridas perdieron un cuadro suelto en los vuelos o en la selección. Todas se hicieron con el equipo cargado, y sin una traza no se sabe si la causa es la app. El criterio sigue en cero y falta medirlo con el equipo libre.

### Entrega, 19 y 20 de diciembre de 2026

**Delegué**

- Diagnosticar y arreglar el flujo de iOS en CI, que se quedaba colgado tras compilar. El agente encontró la causa en un error conocido de Flutter y aplicó su arreglo oficial.
- Seguir paso a paso la skill para añadir un criterio, en una copia desechable.

**Decidí yo**

- Dejar Safari y Firefox fuera de esta entrega, como pendientes: el enunciado solo nombra Chrome.
- No configurar todavía el secreto de la revisión automática: sin él, el paso se omite y no bloquea.
- Aprobar en Claude Code el servidor MCP de Dart del repositorio.
- Recuperar la historia del bloque 14 con un pull request sin cambios, en lugar de dejar `main` con el bloque aplastado.
- Que una comprobación se pueda posponer, solo si el README la nombra en sus pendientes, en lugar de etiquetar la versión con la verificación en rojo.

**Lo que encontró la revisión**

- Cifras del README que ya no valían: el número de tests y el mínimo de mutation testing, que no es el mismo en cada paquete.
- La descripción del video decía más de lo que muestra: Charizard ya estaba guardado al empezar, y el aviso de sin conexión llega con el primer fallo, no al recargar.
- El criterio AC-H5 sin actualizar al estado pospuesto.

**Lo que le corregí al agente**

Integró el pull request del bloque 14 aplastando sus commits, aunque la regla G-P7 y la skill de cerrar un bloque piden integrar sin aplastar. Se recuperó la historia sin reescribir `main`.
