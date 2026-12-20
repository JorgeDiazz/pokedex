# Supuestos

Vacíos o ambigüedades del [enunciado](../specs/00-brief.md) y cómo los resolvimos. Cada uno es una interpretación nuestra, no algo que la prueba diga.

| ID | Lo que el enunciado deja abierto | Lo que asumimos | Afecta |
|---|---|---|---|
| A#1 | "Un día de desarrollo efectivo" no dice cuántas horas ni si incluye preparar | Decisión de Jorge: el trabajo se reparte entre el jueves 17 y el domingo 20 de diciembre y el tiempo no es motivo para recortar. Se anota el tiempo efectivo real de cada bloque y el README lo reporta tal cual, separando preparación de construcción | [03-plan](../specs/03-plan.md), P-2 |
| A#2 | Pide un estado vacío, pero la API nunca devuelve una primera página vacía | Vacío es no tener nada que mostrar por falta de conexión y de datos guardados, es decir, la primera apertura sin red. También aplica si la API devolviera cero resultados. Cualquier otro fallo de la primera página es un error | AC-L6, AC-L7 |
| A#3 | "Datos persistidos previamente" no precisa qué datos | Cubre las páginas del listado ya cargadas, los detalles ya visitados y las imágenes ya vistas. No se descarga por adelantado lo que el usuario no ha visto | AC-O1 a AC-O4 |
| A#4 | No dice si offline en Web incluye recargar la pestaña sin conexión | Sí lo incluye. Flutter ya no trae un service worker que lo haga, así que se escribe uno propio | AC-O11, [0004](decisions/0004-offline-on-web.md) |
| A#5 | "Al menos dos layouts por ancho" no fija el corte | Un corte en 840 px, el umbral de pantalla expandida de Material 3. Por debajo, una columna de navegación; desde ahí, listado y detalle lado a lado | AC-R2, AC-R3 |
| A#6 | "Landscape soportado" no dice qué debe pasar | Girar no rompe el layout, conserva los ítems y la selección, y deja a la vista el mismo primer ítem | AC-R4 |
| A#7 | "Información relevante, a elección" en el detalle | Nombre, número, arte oficial, tipos, altura, peso, habilidades y estadísticas base. Los movimientos se dejan fuera: son la mayor parte del peso de la respuesta y no caben bien en una pantalla | AC-D1 |
| A#8 | El listado de la API mezcla especies y formas alternativas, con ids desde 10001 | Se muestra lo que la API devuelve, sin filtrar, y cada ítem conserva su id real | AC-L3 |
| A#9 | Ofrece tres tipos de paginación sin preferir uno | Scroll infinito con páginas de 20, que es el tamaño por defecto de la API | AC-L8 |
| A#10 | No dice cuánto tiempo vale un dato guardado | 24 horas, que es la vigencia que la propia API declara en sus cabeceras. Los datos de Pokémon casi no cambian | AC-O5, [0003](decisions/0003-cache-policy.md) |
| A#11 | No menciona idiomas | Interfaz en español e inglés. Se traducen los tipos y las estadísticas, que son conjuntos cerrados. Los nombres de Pokémon y de habilidades no se traducen: la API los entrega en inglés y traducirlos pediría una petición extra por cada uno | AC-I1, AC-I2 |
| A#12 | "Flutter Web (Chrome)" no menciona otros navegadores | Chrome es el navegador de referencia, porque es el que nombra el enunciado. Safari y Firefox no se comprueban en esta entrega, por decisión de Jorge: quedan en los pendientes del README. La prueba automatizada corre solo en Chrome porque el soporte de `flutter drive` para los otros es experimental | AC-R1, AC-E10 |
| A#13 | No dice si el repositorio debe ser público ni si se espera un demo | Repositorio público en GitHub y demo web público. El README lleva un aviso de que es un proyecto de evaluación sin relación con los dueños de la marca Pokémon | AC-E1, AC-E6 |
| A#14 | No menciona el uso de IA | Se usa, porque la vacante lo pide como requisito, y se documenta en `ai/notes.md`: qué se delegó, qué se decidió a mano y qué se le corrigió | README |
| A#15 | iOS aparece como plataforma, sin pedir publicación | Se verifica en simulador de iOS y en Android. No se publica en tiendas; para probar en Android hay un APK en las releases de GitHub | AC-R1, AC-E12 |
| A#16 | No dice en qué idioma entregar | README, especificación y decisiones en español, como el enunciado. Código, comentarios y commits en inglés | AC-E1, AC-E5 |
| A#17 | No pide video | Se entrega un video corto del modo sin conexión, enlazado en el README | AC-E9 |
| A#18 | No dice cómo saber que no hay conexión | Dos señales: lo que reporta el sistema y el fallo de una petición. La del sistema puede equivocarse, por ejemplo con wifi sin internet, así que solo alimenta el aviso y nunca bloquea una petición | AC-O1, AC-N4 |
| A#19 | Valora un alcance pequeño bien resuelto, y no dice con qué nivel de ingeniería | Decisión de Jorge: el alcance de producto se mantiene pequeño y la ingeniería se hace como en un proyecto grande, porque migrar después cuesta más. Lo que queda fuera de alcance queda por razones técnicas o de producto, nunca por tiempo | [0001](decisions/0001-architecture.md), G-P8 |
| A#20 | No da nombre ni identificador para la app | Nombre "Pokédex" e identificador `com.jorgediaz.pokedex`. El demo usa la dirección por defecto del proyecto de Firebase | AC-U2, AC-E6 |
| A#21 | No dice cómo se actualizan los datos ya guardados | Vigencia de 24 horas y una acción de actualizar a mano. No se usa ETag porque la API no expone esa cabecera al navegador | AC-L14, AC-O5 |
