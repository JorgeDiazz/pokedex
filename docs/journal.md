# Bitácora de decisiones

Qué se decidió, qué se cambió y por qué, en orden. Cada entrada dice quién tomó la decisión y dónde quedó escrita. Las razones completas están en las [decisiones](decisions/); aquí queda el recorrido, incluidos los cambios de rumbo.

## Preparación, 17 de diciembre de 2026

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 1 | El enunciado se resume con un ID por requisito antes de proponer nada | Para no preguntar ni decidir algo que el enunciado ya responde | Jorge, tras corregir al agente | [00-brief](../specs/00-brief.md) |
| 2 | Especificación escrita antes del código: criterios con ID, reglas, supuestos y decisiones | El proyecto lo construyen agentes en buena parte; necesitan saber qué es "terminado" y por qué se eligió cada cosa | Jorge | [specs/](../specs/) |
| 3 | Arquitectura: de tres paquetes al estilo VGV a Clean ligera, con dominio y datos como paquetes y presentación en `lib/` | Un dominio explícito se explica mejor y las capas quedan impuestas por los paquetes, no por convención | Jorge cuestionó la primera propuesta; el agente la replanteó | [0001](decisions/0001-architecture.md) |
| 4 | La imagen del listado sale del id, sin pedir el detalle de cada Pokémon | El listado de la API no trae imágenes y el enunciado pide no disparar cientos de peticiones | Agente, aceptado | [0002](decisions/0002-list-image.md) |
| 5 | Flutter 3.50.3, Firebase Hosting para el demo, interfaz en español e inglés, commits sin coautoría | Decisiones de proyecto | Jorge | [0007](decisions/0007-toolchain-and-testing.md) |
| 6 | Golden tests solo en macOS, que es también el sistema de CI | Las imágenes varían entre sistemas aunque el texto se reemplace por bloques | Agente, tras la revisión independiente | 0007 |
| 7 | El aviso de "sin conexión" usa también la señal del sistema, que nunca bloquea una petición | Con datos vigentes no hay petición, así que nada revelaba la falta de red | Revisión independiente | AC-O1, AC-N4 |
| 8 | Error y vacío del listado quedan como casos excluyentes | Abrir sin red y sin datos cumplía los dos | Revisión independiente | AC-L6, AC-L7 |

## 17 de diciembre de 2026: se construye como proyecto grande

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 9 | Premisa: alcance de producto pequeño, ingeniería de proyecto grande | Migrar después cuesta más que hacerlo bien desde el inicio | Jorge | [0001](decisions/0001-architecture.md), A#19 |
| 10 | El tiempo deja de ser motivo para recortar. Se elimina el presupuesto de ocho horas con lista de recortes y se reparte el trabajo del jueves 17 al domingo 20. El tiempo real se anota y se reporta | El presupuesto obligaba a dejar fuera cosas que hacen robusta la entrega | Jorge | [03-plan](../specs/03-plan.md), G-P8 |
| 11 | Modelos de la API generados con `json_serializable`. El agente había recomendado escribirlos a mano por ser solo tres | Con generación cada campo se declara una vez y hay menos código que revisar. El criterio pasa a ser cuánto cuesta migrar, no el tamaño de hoy | Jorge | [0007](decisions/0007-toolchain-and-testing.md), G-P3 |
| 12 | Almacenamiento: de `hive_ce` a `drift`, con la base local como única fuente de lo que se pinta | El almacenamiento es lo más caro de cambiar después. SQL da esquema versionado, migraciones probadas y consultas | Agente, aplicando la premisa 9. Verificado que resuelve, genera y compila para Web | [0003](decisions/0003-cache-policy.md) |
| 13 | El repositorio separa leer de sincronizar. El Cubit del listado pasa de una suscripción por página a una sola | Con la base como fuente, el stream sale de una consulta y el Cubit se simplifica | Agente, consecuencia de 12 | [0005](decisions/0005-state-with-cubit.md) |
| 14 | Rutas tipadas con `go_router_builder` | El proyecto ya genera código, y un parámetro mal escrito deja de compilar | Agente, aplicando 9 | [0006](decisions/0006-navigation-and-layout.md) |
| 15 | Sistema de diseño en su propio paquete, con tokens y tema claro y oscuro | Meter tokens después obliga a tocar todas las pantallas | Agente, aplicando 9 | 0001, AC-U1, G-U4 |
| 16 | Lo que era opcional se construye: recarga sin conexión en Web, reintento automático, vistas previas, mutation testing y video | Consecuencia de 10 | Jorge | [01-acceptance](../specs/01-acceptance.md) |
| 17 | Se añaden: actualizar a mano, tope de imágenes, prueba de punta a punta, cobertura mínima en CI, entrega continua, punto único de errores y ancla del primer ítem al girar | Prácticas de proyecto grande que antes quedaban fuera por tiempo | Agente, aplicando 9 y 10 | 01-acceptance |
| 18 | El harness de IA es un entregable con decisión, criterios y bloque propios | Estaba reducido a "escribir `AGENTS.md`" dentro del andamiaje | Jorge | [0008](decisions/0008-ai-harness.md), AC-H1 a AC-H8 |
| 19 | No se revalida con ETag | La API responde 304, pero no expone esa cabecera al navegador. Comprobado contra la API | Agente | 01-acceptance, A#21 |
| 20 | No se añaden casos de uso, paquetes por feature, sabores ni contenedor de inyección | Serían trámite a cualquier tamaño. Cada uno tiene escrita la condición que lo haría aparecer | Agente, aplicando 9 | 0001 |
| 21 | Toda decisión se documenta el mismo día en esta bitácora | Es la base para sustentar el proyecto | Jorge | G-P9 |
| 22 | Se adoptan las convenciones de Flutter con las que Jorge trabaja en sus otros proyectos: cobertura mínima de 80 % por archivo, tests en orden aleatorio, `json_serializable` con `snake_case`, tokens para todo valor visual y componentes sin textos propios | Ya eran su estándar y coinciden con lo decidido | Jorge | [0007](decisions/0007-toolchain-and-testing.md), G-T6, G-A6 |
| 23 | Tres diferencias deliberadas frente a esas convenciones: hay un paquete de dominio con los contratos, no se usa `cached_network_image` y no se usa `google_fonts` | El dominio hace explícita la frontera con los datos. Los otros dos paquetes no sirven sin conexión en Web | Agente, por confirmar con Jorge | [0001](decisions/0001-architecture.md), [0004](decisions/0004-offline-on-web.md) |

## 17 de diciembre de 2026: segunda revisión independiente

Otro agente leyó la especificación reescrita como quien tiene que construirla sin poder preguntar. Lo que encontró y lo que cambió:

| # | Hallazgo | Qué cambió | Dónde |
|---|---|---|---|
| 24 | La comprobación de trazabilidad habría dejado CI en rojo desde el harness hasta la entrega | Solo exige los criterios de bloques ya cerrados; los demás salen como pendientes | AC-H5, [0008](decisions/0008-ai-harness.md) |
| 25 | El hook de cierre de turno podía atrapar al agente en mitad de un ciclo de test primero | La verificación rápida es formato y análisis, y se devuelve una sola vez | AC-H3, 0008 |
| 26 | Al contrato del repositorio le faltaba el fin de la lista, las imágenes y la cancelación | Asegurar una página devuelve su resultado, hay operación de imagen y señal de cancelación | [0005](decisions/0005-state-with-cubit.md), [0004](decisions/0004-offline-on-web.md) |
| 27 | Actualizar no decía qué pasaba con lo ya cargado | El listado vuelve al inicio con una página a la vista | AC-L14 |
| 28 | El aviso de "sin conexión" podía quedarse pegado | Al volver la red, cada pantalla vuelve a asegurar lo que muestra | AC-O10, 0005 |
| 29 | En Flutter 3.50 Material vive en el paquete `material_ui`. Comprobado en el SDK | Se permite en `app_ui` y en la app, y se prohíbe el import antiguo | G-A6, G-U5 |
| 30 | El 100 % de cobertura en datos no era alcanzable: `drift` no registra ejecución en las declaraciones de tablas | Lista explícita de lo que no cuenta | AC-E11, [0007](decisions/0007-toolchain-and-testing.md) |
| 31 | Con el detalle como ruta hija no se pueden pintar dos paneles | Dos rutas hermanas que construyen la misma página | [0006](decisions/0006-navigation-and-layout.md) |
| 32 | Sin conexión en Web: faltaba responder las navegaciones, y las cabeceras debían estar desde el primer despliegue | El service worker responde con `index.html`; las cabeceras pasan al bloque de entrega continua | 0003, 0004, [03-plan](../specs/03-plan.md) |
| 33 | El orden del plan tenía dependencias al revés | CI entra en el andamiaje, el punto único de errores también, y la revisión automática pasa al harness | 03-plan |
| 34 | La prueba de punta a punta solo corría en Chrome sin una razón técnica | Corre también en simulador de iOS y emulador de Android. Safari y Firefox se comprueban a mano | AC-E10, A#12 |

## 17 de diciembre de 2026: diseño de pantallas

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 35 | Diseño hecho antes del código, con las 27 pantallas y estados en un lienzo | Ninguna pantalla se implementa de memoria, y los estados de error, vacío y sin conexión se diseñan igual que el caso feliz | Jorge pidió diseñar primero; un agente lo ejecutó | [0009](decisions/0009-visual-design.md) |
| 36 | Dirección visual de obra de consulta: superficies neutras, sin sombras, color solo para los tipos | Para no parecerse a las entregas habituales y para que el color signifique algo | Agente de diseño, por confirmar con Jorge | 0009 |
| 37 | Una sola fuente variable, Recursive, para texto y números | Números alineados sin una segunda fuente, y licencia que permite empaquetarla | Agente de diseño, por confirmar con Jorge | 0009 |

## 17 de diciembre de 2026: cómo entra el trabajo al repositorio

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 38 | Todo entra a `main` por pull request, también la especificación, y los integra Jorge | Un control del equipo de desarrollo impide que un agente suba a `main`. El agente propone; una persona integra | Jorge, por su configuración | G-P7, [03-plan](../specs/03-plan.md) |
| 39 | Los commits del repositorio llevan la identidad personal de Jorge en GitHub | La identidad por defecto del equipo era la de su trabajo actual | Agente, al revisar antes del primer commit | Configuración local del repositorio |
| 40 | El diseño se rehace: debe llamar la atención desde el primer minuto, con animaciones y efectos, sin dejar de verse profesional | La dirección sobria de la decisión 0009 no destacaba lo suficiente | Jorge | [0009](decisions/0009-visual-design.md), en revisión |
| 41 | El lienzo lo revisan siete agentes especialistas en paralelo: experiencia de uso, dirección de arte, movimiento, accesibilidad, viabilidad de efectos en Flutter, recursos de diseño e inspiración visual | Varias miradas independientes antes de rehacer, en lugar de una sola opinión | Jorge pidió la flota; el agente la armó | 0009, en revisión |

## 17 de diciembre de 2026: verificaciones de riesgo

| # | Qué | Resultado | Quién | Dónde |
|---|---|---|---|---|
| 42 | La base de datos corriendo en Chrome, con y sin cabeceras de aislamiento, con `--wasm` y recargando sin conexión | Funciona en todos los casos. La decisión de usar `drift` se mantiene | Agente, en un proyecto desechable | [0003](decisions/0003-cache-policy.md) |
| 43 | El service worker no guardaba el motor gráfico en la primera visita, porque esos archivos se piden antes de que él controle la página | La página le avisa qué cargó. Con eso basta una visita para recargar sin conexión | Agente | [0004](decisions/0004-offline-on-web.md) |

## 17 de diciembre de 2026: andamiaje

Lo que comprobó la verificación de dependencias y rutas, hecha en un proyecto desechable antes de construir, y lo que se decidió al montar el andamiaje.

| # | Qué | Resultado | Quién | Dónde |
|---|---|---|---|---|
| 44 | Todas las dependencias, resueltas juntas | Resuelven en sus últimas versiones, sin relajar ninguna | Agente, en un proyecto desechable | [0007](decisions/0007-toolchain-and-testing.md) |
| 45 | Un solo comando para regenerar el código de todo el workspace | `dart run build_runner build --workspace` genera modelos, base de datos y rutas | Agente | 0007 |
| 46 | Dos rutas hermanas que construyen una página con la misma clave | La página conserva su estado al ir de una a otra. No hace falta una ruta contenedora | Agente | [0006](decisions/0006-navigation-and-layout.md) |
| 47 | `mutation_test` dentro del workspace | Corre desde el directorio del paquete | Agente | 0007 |
| 48 | Tests en orden aleatorio | Funciona con `flutter test` y con `dart test` | Agente | 0007 |
| 49 | La cobertura se exige con un script propio, `tool/coverage_gate.dart`, y no con `very_good test` | `very_good test` no aplica un mínimo por paquete en una corrida ni tiene mínimo por archivo | Agente, tras la verificación. Encargo de Jorge | 0007, G-T6 |
| 50 | `bloc_tools` entra como dependencia de desarrollo | `tool/check.sh` corre `bloc lint` con la versión fijada en `pubspec.lock`, sin instalar nada global en CI | Agente, por confirmar con Jorge | 0007 |
| 51 | `tool/check.sh` analiza una copia con `bloc lint` cuando el repositorio está bajo un directorio oculto | `bloc lint` ignora esos archivos y terminaba sin analizar nada en las copias de trabajo de los agentes | Agente, por confirmar con Jorge | 0007 |
| 52 | La variante de plataforma de los golden solo se escribe al actualizarlos | No se versiona, así que en un clon limpio la comparación fallaba | Agente | 0007, G-T3 |
| 53 | El test de arquitectura clasifica cada dependencia de la app: compartida, o solo para `lib/app/` | Una lista de plugins prohibidos se queda vieja en cuanto alguien añade uno. Así, añadir una dependencia obliga a decidir dónde se puede importar | Agente, por confirmar con Jorge | G-A3 |

## 17 de diciembre de 2026: nueva dirección visual

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 54 | Dirección visual Cartel: un afiche por Pokémon, con campo de color de sus tipos, número gigante y tipografía de exhibición | Es la que más llama la atención en los primeros segundos y la más barata de pintar en Flutter | Jorge, tras usar tres prototipos interactivos | [0009](decisions/0009-visual-design.md) |
| 55 | Se descartan Aurora y Álbum como base, y se toma una pieza de cada una: el radar de estadísticas, y el vuelo de regreso con el contador de abiertos | Aurora impacta menos al contener el brillo; Álbum se lee menos sobria y su rejilla complica el giro | Jorge, con la recomendación del agente | 0009 |
| 56 | Las estadísticas van en barras por defecto, con un radar como segunda vista. La escala del radar se explica desde un botón de información | Jorge probó el radar en el prototipo: lo quiso como alternativa, no como vista principal. Una leyenda fija no se entendía, así que pidió un botón que la explicara al tocarlo | Jorge | AC-D6, [0009](decisions/0009-visual-design.md) |
| 57 | El listado es neutro y las filas se colorean al abrir su detalle | El listado no conoce los tipos sin pedir cada detalle. La marca además dice qué se puede abrir sin conexión | Agente revisor de experiencia de uso | AC-L15 |
| 58 | Movimiento propio con lo que trae Flutter, sin paquetes de animación, bajo reglas escritas | Los paquetes habituales están sin mantener o piden archivos aparte, y el framework ya trae resortes | Agentes de movimiento y de viabilidad, contra el código de Flutter 3.50.3 | [0010](decisions/0010-motion.md) |
| 59 | Sin desenfoque ni opacidad por fila, y el color ambiente sale del tipo, no de la imagen | Es lo que mantiene fluida la app en Android de gama baja y en Web | Agente de viabilidad | 0010, G-U6 |
| 60 | Cuatro fallos de accesibilidad del primer diseño pasan a ser criterios: texto al 200 %, botón de actualizar en móvil, foco en dos paneles y anuncios a lectores de pantalla | Los midió el agente de accesibilidad sobre el lienzo | Agente de accesibilidad | AC-R8, AC-L14, AC-R5, AC-R9 |

## 17 de diciembre de 2026: tamaños táctiles

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 63 | Todo control mide y se ve de al menos 48 por 48 px, y ningún texto baja de 12 px. En teléfono, un control con varias opciones ocupa el ancho completo | En el prototipo, los botones de barras y radar medían 28 px de alto con un área invisible alrededor, y varios rótulos estaban a 11 px o menos. Jorge lo notó al usarlo | Jorge | AC-R8, G-U10 |

## 17 de diciembre de 2026: formato de commits y ramas

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 61 | Los commits y las ramas siguen el estándar que Jorge usa en todos sus proyectos: título según Conventional Commits, cuerpo en lista con verbos en pasado, ramas en `snake_case` | Los títulos ya cumplían; los cuerpos eran párrafos y tres ramas del plan usaban guiones. El agente no había consultado ese estándar antes del primer commit | Jorge lo pidió; el agente lo corrigió | G-P4, G-P10, G-P11 |
| 62 | La rama del andamiaje se reescribe antes de integrarla, y `tool/check.sh` rechaza un mensaje que no cumpla | Un estándar que no se comprueba se pierde con el primer descuido | Agente | [0007](decisions/0007-toolchain-and-testing.md) |

## 17 de diciembre de 2026: correcciones del andamiaje

Un agente que no escribió el andamiaje lo revisó sembrando violaciones en una copia. Esto cambió antes de abrir el pull request:

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 64 | El punto único de errores escribe en la consola en todos los modos de compilación, y la app corre dentro de una zona protegida | El registro que usaba no hace nada en release ni en Web, y en Web los errores asíncronos no llegaban al manejador de la plataforma | Revisión independiente | AC-N5 |
| 65 | La cobertura falla si un archivo de `lib/` no aparece en el reporte, y descubre los paquetes desde el workspace | Un archivo que ningún test carga era invisible y pasaba con 100 % | Revisión independiente | G-T6, [0007](decisions/0007-toolchain-and-testing.md) |
| 66 | La verificación guarda el estado del código generado antes de correr cualquier otro comando | Instalar dependencias regeneraba las traducciones y ocultaba que estaban desactualizadas | Revisión independiente | G-P3 |
| 67 | Se eliminó un test que solo ejercitaba su propio doble, y cada test cita solo los criterios que ejercita | Un test que no puede fallar y una cita falsa engañarían a la trazabilidad | Revisión independiente | G-T2, AC-H5 |
| 68 | URLs sin `#` en Web | Lo pedía la decisión de navegación y faltaba en el andamiaje | Revisión independiente | [0006](decisions/0006-navigation-and-layout.md) |
| 69 | Un identificador personal de Apple, que el proyecto de iOS traía por defecto, se quitó de toda la historia de la rama antes de integrarla | El repositorio es público | Revisión independiente | Historial de la rama |

## 18 de diciembre de 2026: primera integración de código

| # | Qué | Resultado | Quién | Dónde |
|---|---|---|---|---|
| 70 | Los mensajes de los ocho commits que ya estaban en `main` se reescribieron al estándar, sin cambiar el contenido | El repositorio tenía horas y nadie más lo había clonado. Jorge subió la historia nueva, porque el control de su equipo no deja a un agente subir a `main` | Jorge | G-P4, G-P11 |
| 71 | Primera corrida de CI, sobre el andamiaje | Pasó en macOS a la primera. El golden generado en el equipo de desarrollo coincide con el de CI, así que se mantiene la estrategia de generar y comprobar los golden solo en macOS | Agente | [0007](decisions/0007-toolchain-and-testing.md), G-T3 |
| 72 | El andamiaje se integró con un commit que lleva el título del pull request y su número | Así el historial de `main`, leído por su primera línea, muestra un bloque por entrada | Agente, con autorización de Jorge para integrar en este repositorio | G-P7, G-P11 |
| 73 | Una rama ya integrada no se borra a mano mientras otro pull request se apoye en ella | GitHub cerró ese pull request. Se reabrió y se apuntó a `main` | Agente, tras equivocarse | Notas del harness |

## 18 de diciembre de 2026: el test primero, en su propio commit

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 74 | El test que falla va en un commit `test:` propio, antes del commit `feat:` o `fix:` que lo hace pasar | Es el estándar con el que Jorge trabaja y un control de su equipo lo exige. La regla anterior pedía test y código en el mismo commit; los commits del andamiaje, ya integrados, siguen esa forma | Jorge, por su estándar. Lo detectó el agente que construyó el harness | G-T4, [0007](decisions/0007-toolchain-and-testing.md) |

## 18 de diciembre de 2026: entrega continua y harness

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 75 | La identidad de despliegue solo admite corridas sobre `main`. Un pull request compila sin credenciales y su vista previa la publica otro flujo, que corre con los archivos de `main` | La revisión independiente del bloque 2 mostró que, admitiendo cualquier corrida del repositorio, un pull request podía cambiar su propio flujo y publicar o borrar el sitio en vivo | Lo encontró el agente revisor. El arreglo lo decidió el agente | [0007](decisions/0007-toolchain-and-testing.md), AC-E12 |
| 76 | Hosting reescribe hacia la app solo las rutas sin extensión | Con todas reescritas, un archivo que faltara se respondía con `index.html`, guardado en caché por un año | Agente revisor | [0004](decisions/0004-offline-on-web.md) |
| 77 | `main` queda sin protección en GitHub | La única cuenta con permiso de escritura es la de Jorge: nadie más puede escribir en `main` ni, por tanto, desplegar. El día que entre un segundo colaborador, proteger `main` pasa a ser el primer paso | Jorge | [0007](decisions/0007-toolchain-and-testing.md), G-P7 |
| 78 | Quien construye un bloque no sube su rama hasta que pasa la revisión | Reordenar commits ya subidos exige sobrescribir la rama en GitHub. Revisando en local, la rama se sube una sola vez y con su historial definitivo | Agente, tras tropezar con ello en los bloques 2 y 3 | Notas del harness |
| 79 | Los bloques 2 y 3 reordenaron sus commits antes de integrarse: cada `feat` o `fix` con lógica quedó precedido de su `test` | Aún no estaban en `main`, así que podían seguir la regla nueva. Los commits del andamiaje, ya integrados, conservan la forma anterior | Agente | G-T4 |

## 18 de diciembre de 2026: cierre del harness

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 80 | Una comprobación manual pendiente no impide cerrar un bloque, pero la matriz la muestra siempre, tenga test el criterio o no. Un modo estricto falla con cualquier pendiente, para correrlo antes de etiquetar una versión | Algunas comprobaciones solo se pueden hacer más adelante: la revisión automática necesita un secreto que añade Jorge | Agente | AC-H5, [convenciones](conventions.md) |
| 81 | El test de los hooks ahora comprueba qué script corre en cada evento, y el guardián de archivos generados resuelve la ruta antes de decidir | La revisión independiente mostró que el test seguía en verde con la configuración apuntando a otro script, y que el guardián se saltaba con mayúsculas, con `..` o con un enlace | Agente revisor | AC-H3 |
| 82 | Al agente que revisa pull requests en CI se le limitó qué puede leer y qué comandos puede ejecutar | Con lectura libre y credenciales en el entorno, un texto malicioso en un pull request podía hacer que las publicara en un comentario | Agente revisor | AC-H8 |
| 83 | Los pull requests se integran de uno en uno, y la rama siguiente se reacomoda en local antes de subirse | La matriz de trazabilidad es un archivo generado y dos ramas en paralelo la cambian las dos. Construir sigue siendo en paralelo; integrar, no | Agente | Skill `close-block` |
| 84 | CI no consiguió máquina macOS en 15 minutos una vez y GitHub canceló el trabajo | No fue un fallo del código y la corrida siguiente pasó. Si se repite, lo que no sean los golden pasa a correr en Linux | Agente | [0007](decisions/0007-toolchain-and-testing.md) |

## 18 de diciembre de 2026: dominio

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 85 | Asegurar una página no devuelve datos. Lo que se muestra, el fin de la lista y el estado vacío salen del stream de la base, con el tamaño de página como constante del dominio | La revisión del contrato mostró dos datos de "hay página siguiente" sin regla entre ellos: con todo guardado de una sesión anterior, una sesión nueva habría creído que la lista terminaba tras la primera página | Lo encontró el agente revisor. La regla la decidió el agente | [0005](decisions/0005-state-with-cubit.md), AC-L11 |
| 86 | El listado entrega el total de la API, que se guarda con la página | El encabezado que dice cuántos se han abierto lo necesita y el contrato no lo daba | Agente revisor | AC-L15, [0003](decisions/0003-cache-policy.md) |
| 87 | AC-D7 se acotó: el número se muestra siempre desde el primer instante; el nombre y la imagen, cuando el Pokémon ya se conoce. En un enlace directo a uno nunca cargado aparecen al llegar el detalle | Como estaba no se podía cumplir: sin nada guardado, el nombre no existe hasta que responde la API | Agente, tras la revisión | AC-D7 |
| 88 | El test de arquitectura del dominio pasó de prohibir librerías a permitir solo una lista | Con `drift` y `http` importados en el dominio, toda la verificación seguía en verde | Agente revisor | G-A1 |
| 89 | Datos y Cubits se construyen en paralelo a partir del contrato, sin poder cambiarlo | Por eso el contrato se revisó antes, leído como lo lee quien tiene que implementarlo sin preguntar. Los doce puntos que la especificación dejaba abiertos quedaron escritos en la decisión | Agente | [0005](decisions/0005-state-with-cubit.md) |

## 18 de diciembre de 2026: CI en Linux y trazabilidad por bloque

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 90 | CI corre la verificación en Linux. Los golden se comparan en macOS, en un flujo aparte que solo corre cuando un pull request puede cambiar una imagen | Ese día 4 de 12 corridas se cancelaron tras 15 minutos sin máquina macOS, dos de ellas en `main`. Solo los golden necesitan macOS. La primera corrida en Linux pasó en 2 min 23 s | Agente | [0007](decisions/0007-toolchain-and-testing.md), AC-E3, G-P1 |
| 91 | La cobertura se mide sin los golden | Un golden comprueba cómo se ve algo, no cómo se comporta, y en Linux no corren | Agente | G-T3 |
| 92 | La evidencia de un criterio se toma bloque por bloque: un test cuenta solo para el bloque en cuyo lugar vive, y una fila manual, para el bloque que nombra | Los tests del dominio marcaban como probados diez criterios de datos y de pantallas que todavía no existían, y esos bloques habrían podido cerrarse sin tests propios | Lo encontró el agente que construyó el dominio, primer usuario del harness. Lo decidió el agente | AC-H5, [plan](../specs/03-plan.md) |
| 93 | La matriz ya no lleva totales, y dos ramas que prueban criterios distintos se integran sin conflicto. Deja atrás la fila 83 | Los totales cambiaban con cada rama y obligaban a integrar de una en una | Agente | [convenciones](conventions.md) |
| 94 | La verificación ya no reescribe la matriz: si está desactualizada falla, dice cómo regenerarla y sigue con los pasos siguientes | Dejaba el árbol sucio y ocultaba lo que venía después. En mitad de una rama solo tiene que pasar la punta | Agente revisor del repositorio, en su primer uso | AC-H4, AC-H5 |

## 18 de diciembre de 2026: segunda revisión de la entrega continua

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 95 | La identidad de despliegue admite solo los dos flujos de despliegue, además de exigir `main`, y vive en un grupo de identidades propio | La segunda revisión mostró que admitía cualquier flujo de `main` que pidiera credenciales, y que un grupo genérico confía en todo proveedor que tenga dentro | Agente revisor | [0007](decisions/0007-toolchain-and-testing.md), AC-E12 |
| 96 | El script que crea la identidad comprueba, antes de cambiar nada, que quien lo corre administra el repositorio y cuántas cuentas pueden escribir. Con más de una y `main` sin proteger, se niega | Convierte en comprobación la condición con la que se decidió no proteger `main` (fila 77) | Agente | [0007](decisions/0007-toolchain-and-testing.md), G-P7 |
| 97 | El número de pull request que llega con lo compilado pasa tres filtros antes de publicar una vista previa: sin ceros a la izquierda, entre los pull requests de esa corrida y en el commit que se compiló | `005` se resolvía como el pull request 5, y una rama podía crear vistas previas sin límite | Agente revisor | AC-E12 |
| 98 | Regla G-P12: los archivos que ningún compilador lee, como JSON, YAML, scripts y flujos de CI, se validan en la verificación | Con una acción sin fijar a un commit, con permisos totales o con YAML roto, la verificación seguía en verde | Agente revisor | G-P12 |

## 18 de diciembre de 2026: primer despliegue

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 99 | La identidad de despliegue se creó y el primer cambio de `main` publicó el demo | El script se corrió primero sin confirmar, para leer lo que iba a crear, y después de verdad. Solo añadió: una cuenta de servicio con tres roles, un grupo de identidades con su proveedor y dos variables en el repositorio | Agente, con el permiso que Jorge dio el 17 de diciembre | [0007](decisions/0007-toolchain-and-testing.md), AC-E12 |
| 100 | En Hosting real, un archivo con huella que no existe responde 404 sin caché | El emulador lo marcaba como inmutable y era la duda que quedaba abierta. Abierta en `/pokemon/25`, la página queda aislada entre orígenes, que es lo que la base de datos local necesita en Web | Agente | [0004](decisions/0004-offline-on-web.md), AC-E6 |
| 101 | Una rama no puede obtener la identidad | Un flujo de prueba en una rama pidió un token y Google lo rechazó por la condición del proveedor. Es la comprobación de lo que encontró la primera revisión (fila 75) | Agente | [0007](decisions/0007-toolchain-and-testing.md), AC-E12 |

## 18 de diciembre de 2026: datos

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 102 | Las fechas se guardan en milisegundos y el total de la API, en una fila propia | Con precisión de un segundo, dos escrituras en el mismo segundo descolocaban el total y el orden en que sale una imagen del almacén | Agente revisor | [0003](decisions/0003-cache-policy.md), AC-O12 |
| 103 | En Web las peticiones a la API no pasan por la caché HTTP del navegador | PokéAPI declara 24 horas de caché: el navegador podía responder un "actualizar" sin tocar la red, y eso se reportaba como una petición que llegó, incluso sin conexión. La base local es la única caché. El cliente que lo evita se arma en el bloque de plataforma y se comprueba en Chrome | Lo encontró el agente revisor. Lo decidió el agente | [0003](decisions/0003-cache-policy.md), AC-L14 |
| 104 | Un detalle cuya respuesta trae otro id es una respuesta inesperada y no se guarda | Se guardaba bajo el id de la respuesta, y el detalle pedido quedaba vacío para siempre | Agente revisor | AC-N2 |
| 105 | La verificación compara el esquema exportado con las tablas del código | Un cambio hecho a mano en el archivo exportado dejaba todos los pasos en verde | Agente revisor | G-D4 |
| 106 | Cada resultado de red dice cuándo empezó su petición, y el aviso de conexión ignora el fallo de una petición que salió antes de que volviera la red | Tres revisiones de los Cubits seguían encontrando secuencias con el aviso de "sin conexión" atascado, y todas compartían esa causa. Corregirlo en cada Cubit y para cada tipo de petición no terminaba | Agente | [0005](decisions/0005-state-with-cubit.md), AC-O10 |

## 18 de diciembre de 2026: Cubits

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 107 | En el Cubit del listado las operaciones corren de una en una. Una que falla por falta de conexión, cuando la red volvió mientras corría, se repite sin mostrar ese fallo | La primera revisión mostró que una reconexión que llegaba durante una petición se perdía: la petición fallaba, nada reintentaba y la pantalla quedaba en fallo con red. Las marcas que lo corrigieron al principio dejaban más casos sueltos, y esta regla las reemplazó | Lo encontró el agente revisor. La regla la decidió el agente | [0005](decisions/0005-state-with-cubit.md), AC-O10 |
| 108 | La página siguiente solo se pide cuando el listado ya entregó las páginas pedidas, o dice que con ellas se llega al final | El contrato permite que los datos lleguen por el stream después de que la petición termina. En ese hueco se pedía una página antes de mostrar la anterior, y una más allá del final | Agente revisor | AC-L11 |
| 109 | Al volver la red no se repite un "actualizar" que había fallado: se borra su fallo y se aseguran de nuevo las páginas | Repetirlo colapsaría la lista a una página sin que nadie lo pidiera, quizá mucho después | Agente | [0005](decisions/0005-state-with-cubit.md), AC-L14 |
| 110 | Un commit de test que pasa al llegar solo se admite si fija un comportamiento que ya existe, y su título empieza por "pin" | Hace falta distinguir el test que guió un cambio del que solo lo asegura, como el que se añade para que una mutación deje de sobrevivir | Agente | [convenciones](conventions.md), G-T4 |
| 111 | El bloque de Cubits pasó tres revisiones independientes y una reverificación antes de integrarse | Cada una encontró menos: dos errores de fondo, un problema de diseño y dos casos de borde. Entre todas sembraron más de 150 mutaciones | Agente | AC-H4 |

## 19 de diciembre de 2026: sistema de diseño

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 112 | El prototipo aprobado se exportó a `design/`, con sus tokens y lo que la app no reproduce de él | Es la referencia que se lee antes de tocar la interfaz. Lo que se aparta del prototipo queda escrito con su razón, para que no parezca un descuido | Agente | `design/README.md`, [0009](decisions/0009-visual-design.md) |
| 113 | Las dos tipografías se empaquetan en la app recortadas: 141 KB en lugar de 2,6 MB | El diseño usa una fracción de sus pesos y ejes y 208 caracteres. Los nombres de PokéAPI solo usan letras, dígitos y guion. Ninguna de las dos licencias reserva el nombre, así que se conserva, y el recorte se reproduce byte a byte con el script que va junto a las fuentes | Jorge autorizó la descarga. El recorte lo decidió el agente | [0004](decisions/0004-offline-on-web.md), `packages/app_ui/assets/fonts/README.md` |
| 114 | Los botones que son solo un ícono se dibujan con una superficie visible de 48 px, también el de información del radar | El criterio de tamaño táctil dice que ningún botón se ve pequeño con un área invisible alrededor, y el prototipo aprobado tenía una marca de 26 px dentro de un área de 48. Se aplica el criterio por encima del prototipo | Jorge | AC-R8, G-U10, `design/README.md` |
| 115 | Ningún valor visual se escribe a mano en un componente: un test de `app_ui` rechaza duraciones, curvas, colores, espaciados, radios, tamaños de letra y medidas literales fuera de los tokens | La revisión sembró cada uno a mano y toda la verificación siguió en verde. Las vistas previas quedan fuera de esa regla: solo montan un componente y la app no las importa | Lo encontró el agente revisor | AC-M4, G-U4, [convenciones](conventions.md) |
| 116 | El contraste, los tamaños táctiles y el texto al 200 % se comprueban en los dos temas y midiendo lo que se dibuja en pantalla, con las tipografías reales | Con solo el tema claro, el chip de tipo podía usar la tinta equivocada sin que ningún test fallara; en oscuro quedaba texto claro sobre amarillo, ilegible. Midiendo la caja del toque, un botón de 36 px dentro de 48 pasaba | Lo encontró el agente revisor | AC-U4, AC-R8 |

## 19 de diciembre de 2026: pantallas

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 117 | Las pantallas se arman solo con los componentes de `app_ui` y leen sus Cubits del árbol. No crean repositorios ni tienen lógica de negocio | Así la regla de cada estado vive una sola vez, en el Cubit, y cada pantalla se prueba con un Cubit de verdad sobre dobles de los contratos | Agente | [0005](decisions/0005-state-with-cubit.md), G-A3 |
| 118 | Al volver la red, una imagen solo se vuelve a pedir si falló por falta de conexión | Se reintentaban también las que no existen y las que dieron error de servidor: en una prueba, las cargas pasaron de 12 a 24 | Agente revisor | AC-O10, [0005](decisions/0005-state-with-cubit.md) |
| 119 | El tamaño táctil y el texto mínimo se comprueban en cada pantalla y estado, en vertical y apaisado, teléfono y ancho, y en los dos temas | Solo se comprobaban la lista con datos y el detalle cargado: en el pie, en la nota de actualizar y en los estados del detalle sobrevivían botones de 36 px y textos de 6 px | Agente revisor | AC-R8, G-U10 |
| 120 | Las vistas tienen la misma regla que los componentes: ninguna medida, duración ni curva escrita a mano | La revisión encontró catorce medidas escritas a mano en las vistas que el test de arquitectura no veía | Agente revisor | G-U4 |
| 121 | La fila del listado se marca con un solo tipo y las habilidades no dicen cuál es oculta, aunque el prototipo aprobado muestra las dos cosas | El contrato del dominio no trae esos datos: ningún criterio los nombraba, y la revisión del contrato no los vio. Se añaden en un bloque propio, con una migración de la base | Lo encontró el agente que construyó las pantallas | `design/README.md` |

## 19 de diciembre de 2026: plataforma y composición

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 122 | Las dependencias reales se arman en un solo lugar de `lib/app/`: base de datos, cliente HTTP, repositorio, monitor de conexión y un reloj único. El aviso de conexión se crea antes que nada | Ningún bloque del plan lo nombraba, y sin él la app no guardaba nada de verdad | Agente, al ampliar el bloque 12 | [0001](decisions/0001-architecture.md), [0005](decisions/0005-state-with-cubit.md) |
| 123 | En Web las peticiones salen con un cliente que nunca usa la caché HTTP del navegador (`fetch_client`) | El cliente estándar del navegador no deja elegir el modo de caché, y PokéAPI declara 24 horas: un "actualizar" podía responderse sin tocar la red. Comprobado en Chrome con una build de producción | Agente | [0003](decisions/0003-cache-policy.md), AC-L14 |
| 124 | Si el almacenamiento persistente no abre, la app sigue con una base en memoria, pero lo dice: un aviso permanente en pantalla, el reporte por el canal de errores y un plazo de 30 segundos para abrir | La primera versión caía a memoria sin que nadie se enterara: el aviso se escribía donde producción no lo muestra, y "sin conexión" seguía prometiendo datos guardados | Lo encontró el agente revisor. La decisión fue del agente | [0003](decisions/0003-cache-policy.md), AC-O2 |
| 125 | Ningún test puede saltarse, el código de plataforma solo vive en `lib/app/` y una comprobación sigue las importaciones por la rama web | La revisión encontró tres formas de que los tests de navegador no corrieran sin que nada fallara | Agente revisor | G-A8, AC-E11 |
| 126 | Flutter 3.50.3 no mide cobertura del código de la app en Chrome; cada archivo web debe tener un test de navegador que lo importe | Se probaron los dos caminos y ninguno reporta las líneas de la app. En un paquete de Dart puro sí funciona, y es lo que lo cambiaría | Agente | [0007](decisions/0007-toolchain-and-testing.md) |

## 19 de diciembre de 2026: datos que muestra el diseño

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 127 | La fila marcada lleva los dos tipos del Pokémon y la habilidad oculta lleva su etiqueta, como en el prototipo aprobado | El contrato no traía esos datos porque ningún criterio los nombraba (fila 121). Primero se escribieron los criterios, después el dominio, los datos y las pantallas | Agente | AC-L15, AC-D8 |
| 128 | La base de datos pasa a la versión 2 con una migración que conserva lo guardado y marca vencidos los detalles, para traer el dato nuevo | El demo público ya creaba bases en la versión 1 | Agente | [0003](decisions/0003-cache-policy.md), AC-O7 |
| 129 | Cada paso de migración es atómico y se puede repetir | La revisión cortó la migración a mitad de camino y la base quedaba inservible para siempre: cada apertura fallaba por la columna repetida y la app arrancaba siempre en memoria | Lo encontró el agente revisor | AC-O7, skill `change-db-schema` |
| 130 | Lo que un bloque añade se prueba en archivos propios, y son esos los que su fila del plan declara | Con los tests de la rama borrados, la matriz seguía diciendo "con test" en cuatro criterios gracias a tests anteriores de los mismos archivos | Agente revisor | AC-H5 |
| 131 | Ningún texto ni control fuera del cartel puede cruzarse con el arte, en ninguna pantalla, estado, tamaño ni escala de texto | En el detalle compacto, con texto al 200 %, el sprite tapaba parte de un título. La primera comprobación medía una fórmula y solo lo que se pinta debajo, y dejaba pasar lo que se pinta encima | Agente revisor | AC-R8 |
| 132 | El tema claro se construye en cada uso, no una sola vez | Conservaba la plataforma del primer test que lo pedía, y dos órdenes de tests hacían fallar el test de actualizar del listado. La verificación ordena los tests al azar precisamente para destapar esto | Agente | [0007](decisions/0007-toolchain-and-testing.md), [convenciones](conventions.md) |

## 19 de diciembre de 2026: web sin conexión

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 133 | La web tiene un service worker propio, generado al compilar: guarda lo que la app necesita para arrancar, responde con la app guardada a cualquier navegación y nunca guarda nada de PokéAPI ni de los sprites | El de Flutter 3.50.3 no guarda la app. La base local es la única caché de datos | Agente | [0004](decisions/0004-offline-on-web.md), AC-O11 |
| 134 | Una versión nueva espera a que ninguna pestaña use la anterior, y la caché lleva en su nombre la huella de la build, del worker y de las cabeceras de Hosting | Así la app nunca queda mezclada entre dos versiones, y un cambio de cabeceras llega a los visitantes | Agente | [0004](decisions/0004-offline-on-web.md) |
| 135 | La app guardada solo responde a una navegación cuando terminó de guardarse todo lo necesario para arrancar | Una primera visita cortada a medias dejaba, sin red, una página en blanco | Lo encontró el agente revisor | AC-O11 |
| 136 | La verificación comprueba con Node.js la sintaxis del script de arranque de la web | Con un error de sintaxis, la build terminaba bien y el sitio habría quedado en blanco | Agente revisor | G-P12 |
| 137 | El test de "nunca guardar la API" pide como la app, a un servidor que responde como PokéAPI | En sus dos primeras versiones no podía fallar: el servidor no respondía, y después respondía de una forma que ninguna regla real guardaría | Agente revisor | [0003](decisions/0003-cache-policy.md) |

## 19 de diciembre de 2026: comprobación del sitio tras un despliegue

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 138 | La comprobación del sitio publicado reintenta hasta seis veces, con diez segundos entre una y otra, antes de dar un despliegue por fallido | El primer despliegue con el service worker falló su comprobación: segundos después de publicar, el borde de Hosting todavía respondía el archivo nuevo con el 404 de la versión anterior. Un minuto después lo servía bien, y el siguiente despliegue pasó. Un sitio roto de verdad sigue fallando en todos los intentos | Agente | [0007](decisions/0007-toolchain-and-testing.md), AC-E12 |

## 19 de diciembre de 2026: navegación y dos paneles

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 139 | `/` y `/pokemon/:id` construyen la misma página. Desde 840 px de ancho, lista y detalle van lado a lado; por debajo, el detalle se apila sobre la lista, y el atrás del sistema vuelve a ella | Así la lista conserva su lugar y su selección al cruzar el ancho, al rotar y al volver | Agente | [0006](decisions/0006-navigation-and-layout.md), AC-R2 a AC-R4 |
| 140 | El sprite vuela de la fila al cartel y de vuelta, y la portada del panel ancho muestra la vista previa del Pokémon bajo el puntero o el foco | El agente había dejado fuera la vista previa porque otra rama tocaba ese archivo, y eso no es una razón: se construyó | Agente, tras la revisión | AC-M1, AC-R3 |
| 141 | Cada panel tiene su propio grupo de foco, y el detalle lleva el foco a su nombre, o a su primer control cuando muestra un estado | Con dos paneles, Tab saltaba entre la lista y el detalle | Lo encontró el agente revisor | AC-R5 |
| 142 | Nuevo criterio AC-R10: con dos paneles, el detalle abierto con el puntero se anuncia una vez a los lectores de pantalla, sin mover el foco | El anuncio existía, pero su test citaba un criterio que hablaba de otra cosa. Se escribió el criterio que le corresponde | Agente, tras la revisión | AC-R10 |
| 143 | La lista es de una sola columna | La decisión 0006 hablaba de una rejilla que agrega columnas, pero ningún criterio la pide y el prototipo aprobado es de una columna. Se corrigió la decisión | Agente | [0006](decisions/0006-navigation-and-layout.md) |

## 19 de diciembre de 2026: golden de pantallas

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 144 | Cada pantalla tiene sus golden en tres tamaños, teléfono vertical, el mismo apaisado y ventana ancha, en claro y en oscuro, y cada estado deja a la vista lo que lo define | La primera versión dejaba el pie de tres estados fuera de la imagen en el teléfono apaisado: un pie equivocado pasaba sin que nada lo viera | Lo encontró el agente revisor | AC-E4, [0007](decisions/0007-toolchain-and-testing.md) |
| 145 | Las vistas previas y los golden toman cada Pokémon de un único juego de datos | Una vista previa daba a Charizard un solo tipo y quedó así en seis imágenes, mientras otras lo mostraban con dos | Agente revisor | AC-E7 |
| 146 | Una comprobación nueva rechaza una palabra partida en cualquier pantalla | Los golden mostraron que el interruptor de barras y radar partía las palabras en el teléfono apaisado | Agente | AC-R8 |

## 19 de diciembre de 2026: punta a punta y calidad

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 147 | El flujo de punta a punta corre sobre una API falsa en Chrome, en un emulador de Android y en un simulador de iOS: lista, página siguiente, detalle, datos guardados sin red y la página que falta, que llega sola al volver la red | AC-E10 pide las tres plataformas. Chrome bloquea cada pull request. Android no bloquea hasta que su emulador sea estable en CI, e iOS corre después de integrar en `main`, cada semana y a mano, nunca en un pull request, porque sus equipos son lentos y caros | Agente, aplicando la regla de Jorge de no recortar alcance (G-P8) | AC-E10, [0007](decisions/0007-toolchain-and-testing.md) |
| 148 | La medida del movimiento (AC-M6) se corre a mano, en Chrome con el equipo libre y en un Android físico de gama baja, y no en CI ni en emuladores | En el emulador, pintar tarda unos 16,5 ms por la GPU emulada, no por la app, y los equipos compartidos de CI no dan tiempos repetibles | Agente | AC-M6, [0010](decisions/0010-motion.md) |
| 149 | En Chrome, el percentil 90 queda muy por debajo del presupuesto, pero tres de siete corridas perdieron un cuadro suelto en los vuelos o en la selección. El criterio sigue en cero y falta medirlo con el equipo libre y con una traza | Todas las corridas se hicieron con el equipo cargado (carga media de 6 a 12), y los cuadros perdidos caen en momentos distintos. Sin una traza no se sabe si alguno viene de la app: uno cayó al empezar el primer vuelo | Agente, tras la revisión | AC-M6, [0010](decisions/0010-motion.md) |
| 150 | Mutation testing sobre el dominio, los datos y los Cubits, con un mínimo por paquete. Corre antes de cada versión, no en CI | Una corrida completa tarda 22 min. Encontró una regla del 404 con un valor por defecto que nadie usaba, que se quitó, y una página que nada probaba que siguiera vigente, que ahora tiene su test | Agente | AC-E8, [0007](decisions/0007-toolchain-and-testing.md) |
| 151 | El mínimo de los Cubits pasa de 95 a 96 %, y los mutantes que agotan el tiempo cuentan como no detectados | Con 95 % pasaba una corrida con un mutante vivo de verdad. Con 96 %, un mutante vivo más hace fallar la corrida | Lo encontró el agente revisor | AC-E8 |
| 152 | Los datos de las vistas previas quedan fuera de mutation testing del dominio | Son datos de muestra, no reglas. Sus tests detectan 16 de sus 34 mutantes; los 18 que sobreviven cambian valores sueltos que nada promete, y algunos ni siquiera cambian una imagen golden. La primera razón escrita, que los golden detectaban esos cambios, era falsa | Lo encontró el agente revisor | AC-E8 |
| 153 | El trabajo de Android guarda entre corridas lo que baja Gradle | En la segunda corrida de CI, Maven Central respondió 429 (demasiadas peticiones) y Gradle no pudo armar la app. Sin caché, cada corrida le pide todo de nuevo | Agente | AC-E10, [0007](decisions/0007-toolchain-and-testing.md) |

## 19 y 20 de diciembre de 2026: entrega

| # | Qué | Por qué | Quién | Dónde |
|---|---|---|---|---|
| 154 | Safari y Firefox no se comprueban en esta entrega y quedan en los pendientes del README | El enunciado solo nombra Chrome (A#12) | Jorge | A#12, README (P-9) |
| 155 | El secreto de la revisión automática no se configura en esta entrega: verla comentar queda en los pendientes | Sin el secreto el paso se omite con un aviso y no bloquea, y eso ya está comprobado | Jorge | AC-H8, README (P-9) |
| 156 | El servidor MCP de Dart del repositorio queda aprobado y conectado | AC-H6 pedía verlo conectado | Jorge | AC-H6, [lista manual](manual-checklist.md) |
| 157 | En iOS la app guarda y relee lo guardado tras cerrarla, y en el sitio desplegado recarga sin red con lo guardado | Las dos cosas estaban por verificar en 0003 y 0004 | Agente | [0003](decisions/0003-cache-policy.md), [0004](decisions/0004-offline-on-web.md), AC-E9 |
| 158 | Los 28 commits del pull request #25 vuelven a la historia de `main` con el #26, que no cambia ningún archivo y se integra con commit de merge | El agente integró el #25 aplastándolo, contra G-P7, y `main` perdía los commits `test:` en rojo antes del código del bloque 14. Recuperarlos así no reescribe `main` | Agente; el arreglo lo eligió Jorge | G-P7, G-T4 |
| 159 | En CI, el flujo de iOS parchea la herramienta de Flutter con un arreglo que ninguna versión estable trae aún | Flutter 3.50.3 lanza la app antes de que esté listo el flujo de registros del simulador, pierde la dirección del servicio de la VM y espera para siempre ([flutter/flutter#181771](https://github.com/flutter/flutter/issues/181771)): la primera corrida en `main` se canceló a los 45 min. El parche deja de aplicar, y el flujo falla, cuando `.fvmrc` fije una versión que lo traiga | Agente | AC-E10, [0007](decisions/0007-toolchain-and-testing.md) |
| 160 | Una fila de la lista manual puede quedar `Pospuesto`, y el modo estricto la acepta solo si los pendientes del README nombran su criterio | Etiquetar exigía `--strict` en verde, y eso no admitía las comprobaciones que Jorge decidió dejar para después (AC-H8, AC-M6, AC-E12). Así la regla se sigue comprobando con código | Jorge eligió la opción; el agente la implementó | AC-H5, [convenciones](conventions.md) |
| 161 | La skill `add-criterion` dice qué hacer con un criterio de algo ya construido, que llega en verde (un commit `pin`), y con un bloque ya cerrado, y que el control del paso 8 está fuera del repositorio | Un agente la siguió al pie de la letra en una copia desechable para verificarla (AC-H2), y esos cuatro puntos no estaban o no eran ciertos | Agente | AC-H2, `.claude/skills/add-criterion/` |
| 162 | Se publicó la versión `v1.0.0`, con su APK, y el flujo de iOS pasó en `main` ya con el parche de Flutter | El modo estricto pasó sobre lo integrado antes de etiquetar: 18 comprobaciones hechas, 3 pospuestas y ninguna pendiente | Jorge aprobó etiquetar | AC-E12, AC-E10 |

## Entorno, 17 de diciembre de 2026

- Flutter 3.50.3 instalado con FVM. Jorge decidió dejarla además como versión global del equipo; la anterior sigue instalada.
- Licencias de Android aceptadas por Jorge.
- Repositorio `JorgeDiazz/pokedex` clonado. Estaba vacío y es público.
- Proyecto de Firebase `pokedex-87220` localizado en la cuenta personal de Jorge, que quedó como cuenta activa de la CLI por decisión suya.
- Versiones de todos los paquetes verificadas en pub.dev. La base de datos, la generación de código y la serialización se resolvieron juntas en un proyecto de prueba; el conjunto completo se resuelve en la primera tarea del andamiaje.
- Build web de prueba con `--wasm`, `--no-web-resources-cdn` y `--web-content-hash`: compila con la base de datos incluida y produce el manifiesto de archivos que usará el service worker. De ahí salió no guardar por adelantado las variantes del motor gráfico ([0004](decisions/0004-offline-on-web.md)).
- Simulador de iOS y emulador de Android disponibles en el equipo para la verificación manual.
