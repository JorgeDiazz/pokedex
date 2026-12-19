# Tokens del diseño

Los valores del [prototipo](prototype/), tal como están en `packages/app_ui/lib/src/tokens/`. El nombre en código va entre comillas invertidas. Fuera de `app_ui` ningún color, tamaño, espaciado, radio ni duración se escribe a mano (G-U4, G-U7).

## Color

Las superficies y el texto son neutros. El único color es el del tipo (AC-U4).

### Neutros: `AppColors`

| Token | Claro | Oscuro | Para qué |
|---|---|---|---|
| `paper` | `#F4F6F4` | `#0F110F` | El fondo de toda pantalla |
| `paperDim` | `#E8ECE8` | `#1A1D1A` | Fila bajo el puntero, relleno de carga, campo sin color todavía |
| `paperDeep` | `#D9DFD9` | `#272B27` | Fila pulsada, carril de una barra, silueta de un estado |
| `rule` | `#CCD3CC` | `#2D322E` | Líneas finas. Decorativo: nunca lleva información |
| `ink` | `#141A15` | `#E1E6E2` | Texto, íconos, reglas gruesas y controles rellenos |
| `inkSoft` | `#4A534C` | `#A6AFA8` | Texto secundario |

El texto principal sobre el fondo tiene un contraste de 16,3 a 1 en claro y de 15,0 a 1 en oscuro. El secundario, de 7,3 y 8,4; sobre `paperDeep`, que es el peor caso, de 5,9 y 6,4.

`AppOpacity` da los mismos pasos neutros como opacidades de un color, para una superficie que tiene que verse sobre el papel, sobre el campo de un tipo y en los dos temas: `surface` (6 %), `surfaceActive` (12 %) y `rule` (20 %). Con la tinta sobre el papel equivalen a `paperDim`, `paperDeep` y `rule`. El botón de ícono y el de información las usan con el color de su signo: un círculo de 48 con ese fondo y un filete de 1 px, que se oscurece bajo el puntero y al pulsarlo; el de información se llena de tinta mientras su explicación está abierta. El anillo de foco de un control redondo es un círculo.

### Tipos: `AppTypePalette`

Cada tipo tiene cuatro valores por tema: `accent`, `onAccent`, `field` y `onField`. El acento es el mismo en los dos temas y lleva tinta `#141A15` encima. El campo del afiche es el acento en claro y el color profundo en oscuro, con texto `#E1E6E2`. El contraste de cada par está medido y un test lo exige: nunca baja de 4,5 a 1.

| Tipo | Acento y campo claro | Contraste con la tinta | Campo oscuro | Contraste con su texto |
|---|---|---|---|---|
| `normal` | `#BDBAA8` | 9,05 | `#55534A` | 6,10 |
| `fire` | `#FE8F5B` | 7,82 | `#8C2F0A` | 6,58 |
| `water` | `#6FB1FF` | 7,92 | `#0E4A94` | 6,85 |
| `electric` | `#F6CF3A` | 11,70 | `#6B5200` | 5,87 |
| `grass` | `#7BD26B` | 9,49 | `#1F6B24` | 5,21 |
| `ice` | `#86DDE0` | 11,30 | `#0F5F66` | 5,83 |
| `fighting` | `#F5787F` | 6,63 | `#8A1F2B` | 7,19 |
| `poison` | `#C891EC` | 7,34 | `#5E2A86` | 7,72 |
| `ground` | `#DDB877` | 9,42 | `#6E4A12` | 6,27 |
| `flying` | `#A9BEF7` | 9,59 | `#2F4A9A` | 6,47 |
| `psychic` | `#FF86B0` | 7,82 | `#8F1F4E` | 6,72 |
| `bug` | `#B5CC3F` | 9,82 | `#4C5E0C` | 5,70 |
| `rock` | `#CDB86E` | 8,99 | `#5F5020` | 6,26 |
| `ghost` | `#A99AE6` | 7,11 | `#43318F` | 8,01 |
| `dragon` | `#8FA0FF` | 7,27 | `#2B35A8` | 7,63 |
| `dark` | `#A8978D` | 6,29 | `#3F342E` | 9,54 |
| `steel` | `#9DC1CE` | 9,22 | `#2F5564` | 6,38 |
| `fairy` | `#F7A8DC` | 9,75 | `#8A2E6C` | 6,18 |

Con dos tipos, el campo del afiche es un degradado a 125° del primero, hasta el 22 %, al segundo, desde el 78 %. La forma del radar va del primero, al 30 %, al segundo, al 70 %, en diagonal. El lomo de una fila marcada es mitad y mitad.

## Tipografía

Dos familias, empaquetadas en `packages/app_ui/assets/fonts/`: **Big Shoulders Display** para nombres y números, en 800 y en 900, y **Recursive** para el texto, de 400 a 700, con su eje `MONO` en 1 para las cifras que se alinean. Los nombres, los títulos, las etiquetas y los botones van en mayúsculas.

Hay dos escalas: `AppTextStyles.regular` y `AppTextStyles.compact`, para un panel de poca altura como un teléfono en horizontal. La primera no baja de 12 px y la segunda, de 11 (AC-R8). El interletrado está en em.

| Rol | Familia y peso | Tamaño / alto de línea | Compacto | Interletrado |
|---|---|---|---|---|
| `mastTitle`: título de la lista | Display 800 | 76 / 0,8 | 44 | −0,005 |
| `heroName`: nombre en el afiche | Display 800 | 64 / 0,9. Junto al afiche, entre 40 y 108 según el ancho | 40 | 0,005 |
| `rowName`: nombre en una fila | Display 800 | 30 / 1 | 23 | 0,01 |
| `stateTitle`: título de un estado | Display 800 | entre 34 y 56 según el ancho / 0,95 | 28 | 0 |
| `metricValue`: altura y peso | Display 800 | 60 / 0,82 | 26 | −0,005 |
| `radarValue`: valor de un eje | Display 800 | 40 / 0,8 | 23 | 0 |
| `totalValue`: total | Display 900 | 72 / 0,8 | 34 | 0 |
| `numeral`: número del afiche, motivo de un estado, portada | Display 900 | según su caja / 0,78 | 96 | −0,02 |
| `totalLabel` | Display 800 | 26 / 1 | 17 | 0,03 |
| `chip`, `barTitle` | Display 800 | 24 / 1 | 16 el chip | 0,04 el chip |
| `listEnd` | Display 800 | 22 / 1 | 22 | 0,02 |
| `button`, `buttonSmall` | Display 800 | 20 y 17 / 1 | igual | 0,05 |
| `tipTitle` | Display 800 | 16 / 1 | 16 | 0,04 |
| `body`: texto corrido | Recursive 400 | 16 / 1,4 | 14 | 0 |
| `ability`, `metricUnit` | Recursive 600 | 17 | 13 | 0 |
| `statLabel` | Recursive 400 | 14 / 1,4 | 12 | 0 |
| `segment`: opción del interruptor | Recursive 700 | 14 / 1 | 13 | 0,08 |
| `label`: encabezado de un bloque | Recursive 600 | 13 / 1 | 11 | 0,14 |
| `axisLabel`, `tip`, `hint`, `notice` | Recursive 500, 500, 400 y 600 | 13 | 11 el eje, 12 el aviso | 0 |
| `caption`, `tag` | Recursive 600 | 12 | 12 y 11 | 0,08 y 0,1 |
| `heroNumber`, `statValue` | Recursive Mono 600 y 700 | 14 | 12 | 0,05 el número |
| `rowNumber`, `tipValue` | Recursive Mono 600 y 700 | 13 | 12 y 13 | 0,03 el número |
| `captionMono`, `keyCap`, `tick` | Recursive Mono 600, 600 y 700 | 12 | 11, 12 y 11 | 0,08 el contador |

El título de la portada mide el 9 % del alto de su panel, entre 30 y 64 px (`AppTextStyles.coverTitle`).

El texto del sistema hasta el 200 % no desborda nada: un nombre que no cabe se encoge a su ancho, una fila crece, una barra pasa debajo de su nombre y el radar se encoge entero, salvo su botón de información, que conserva sus 48 px. Un texto que se encoge nunca baja de 12 px, ni de 11 en compacto: si a ese tamaño no cabe, pasa a otra línea. Los numerales decorativos no crecen con el texto: son dibujo, y los de la portada se encogen si el texto grande les quita sitio.

## Espaciado, radios y tamaños

| Token | Valor |
|---|---|
| `AppSpacing.s2` a `s48` | 2, 4, 6, 8, 10, 12, 16, 20, 24, 28, 32, 40 y 48 px |
| `AppSpacing.gutter` | 20 px: el margen lateral de una pantalla. 16 en compacto |
| `AppSpacing.block` | 30 px entre los bloques de un detalle. 6 en compacto |
| `AppSpacing.rowNumber`, `keyCap`, `tipSide`, `tipTop` | 3, 7, 15 y 13 px, fuera de la escala, como los da el prototipo: alrededor del número de una fila, a los lados de una tecla y alrededor de la explicación del radar |
| `AppRadius.none` | 0: todo es de esquinas rectas. Solo el botón de ícono y el de información son redondos |
| `AppSizes.touchTarget` | 48 px: lo que mide y como se ve, como mínimo, todo lo que se pulsa (AC-R8, G-U10). El botón de ícono y el de información son un círculo de 48 con su signo en el centro, del tamaño de siempre |
| `AppSizes.hairline`, `outline`, `stroke`, `rule` | 1, 1,5, 2 y 4 px: línea entre filas, contorno de un control, trazo de un ícono y regla gruesa |
| `AppSizes.focusRing`, `focusGap` | Anillo de foco de 3 px, a 2 px del control. Solo aparece con el teclado, y al instante |
| `AppSizes.bar` | 56 px: la barra de un detalle |
| `AppSizes.backdrop`, `coverSprite` | 420 y 384 px: lo más ancho que llegan la silueta de un estado y la imagen de la portada |
| `AppBreakpoints.twoPane` | 840 px: desde ahí, listado y detalle comparten la pantalla |
| `AppBreakpoints.compactHeight`, `compactPaneHeight` | 500 y 460 px de alto: hasta ahí, el listado y el detalle van compactos |
| `AppBreakpoints.largeText` | 1,5: desde esa escala de texto, una pantalla donde los nombres no caben usa un solo panel |

Los tamaños que cambian con la densidad están en `AppMetrics`:

| Token | Normal | Compacto |
|---|---|---|
| `rowHeight` | 88 | 56 |
| `sprite`: sobresale 8 px bajo su fila | 96 | 64 |
| `chipHeight` | 38 | 24 |
| `statHeight`, `statTrack` | 34 y 14 | 20 y 9 |
| `segmentMinWidth` | 96 | 88 |
| `radarGutter`: sitio a cada lado para los valores | 76 | 46 |
| `totalPadding`: entre la regla y el total | 12 | 5 |
| `stateHeight`: alto mínimo de un estado | 340 | 250 |
| `stateMotifGap`, `stateActionGap`: bajo el motivo y sobre la acción de un estado | 26 y 26 | 10 y 12 |
| `skeletonSprite`, `skeletonNumber`, `skeletonGap`, `skeletonName`: el relleno de una fila que carga | 52, 44, 8 y 24 | 36, 44, 5 y 16 |
| `radarNameGap`, `radarFigureGap`: entre el valor de un eje y su nombre, al lado y debajo | 7 y 3 | 6 y 1 |

El afiche mide el 56 % del alto de su panel y nunca menos de 400 px. El arte mide 300 px, o el 78 % del ancho si es menos, y sobresale 48 px por debajo. El radar mide como mucho 300 px de ancho; junto al afiche, lo que dé la altura del panel.

## Movimiento

Detalle en la [decisión 0010](../docs/decisions/0010-motion.md). `AppMotion.of(context)` es el único lugar que lee si el sistema pide menos movimiento (G-U8), y devuelve uno de dos juegos de valores.

| Token | Normal | Con movimiento reducido | Uso |
|---|---|---|---|
| `fast` | 100 ms | 100 ms | Puntero encima, pulsación |
| `quick` | 150 ms | 150 ms | Salidas y fundidos |
| `base` | 250 ms | 150 ms | Entradas pequeñas |
| `emphasis` | 400 ms | 150 ms | Inundación de color, cambio de panel, lomo de una fila |
| `slow` | 600 ms | 0 | Estadísticas |
| `pulse` | 900 ms | 0 | Relleno de carga |
| `rowStagger` | 30 ms, hasta 8 filas | 0 | Filas del primer pantallazo |
| `blockStagger` | 60 ms | 0 | Bloques de un detalle o de un estado |
| `statStagger` | 40 ms | 0 | Estadísticas |

Con movimiento reducido cada entrada es un fundido de 150 ms o aparece en reposo: sin subida, inundación, escalonado ni resortes (AC-M5). Los indicadores de carga siguen: la línea que barre y el giro de un botón ocupado.

| Curva o resorte | Valor | Uso |
|---|---|---|
| `AppCurves.enter` | `cubic-bezier(.05, .7, .1, 1)` | Entradas |
| `AppCurves.exit` | `cubic-bezier(.3, 0, .8, .15)` | Salidas |
| `AppCurves.move` | `cubic-bezier(.2, 0, 0, 1)` | Algo que cambia de lugar, la línea que barre |
| `AppCurves.pop` | `easeOutBack` | Un sprite que acaba de llegar |
| `AppCurves.pulse` | `easeInOut` | El pulso de un relleno de carga, un punto que se enciende |
| `AppCurves.count` | `easeOutCubic` | Una cifra que cuenta hasta su valor |
| `AppCurves.press` | `easeOut` | La entrada de una pulsación, antes del resorte que la devuelve |
| `AppCurves.fade` | `linear` | Un fundido con movimiento reducido |
| `AppSprings.press` | rigidez 1400, amortiguación 67,3 | Soltar una pulsación |
| `AppSprings.settle` | rigidez 380, amortiguación 31,2. Reposa en 500 ms | Barras, radar, arte |

Ninguna secuencia pasa de 900 ms (`AppMotion.longest`) ni se repite, salvo los indicadores de carga (AC-M4). Fuera de los archivos de tokens, ningún componente de `app_ui` escribe una duración, una curva, un color, un espaciado, un radio ni un tamaño de texto: un test del paquete lo comprueba. Una fila encoge su contenido al 98 % al pulsarla y un botón, al 97 %. Bajo el puntero, el sprite de una fila crece al 106 %.

## Componentes

Cada uno tiene su vista previa, en claro y en oscuro, en `packages/app_ui/lib/src/previews/` (AC-E7). Se ven con `flutter widget-preview start` desde `packages/app_ui`.

| Parte del prototipo | Componente |
|---|---|
| Encabezado de la lista con su contador y su regla | `Masthead`, `ProgressRule` |
| Fila, con su marca y su selección | `EntryRow`, `SpritePlaceholder` |
| Pie de la lista | `FooterNote`, `ListEnd` |
| Aviso de conexión | `ConnectionNotice` |
| Rellenos de carga | `SkeletonPulse`, `Skeleton`, `SkeletonRow`, `LoadingLabel` |
| Afiche y su barra | `Poster`, `PosterBar` |
| Tipos, medidas y habilidades | `SectionLabel`, `TypeChip`, `Metric`, `Ability` |
| Estadísticas en barras | `StatBar`, `StatTotal`, `CountUp` |
| Radar, con su botón de información | `StatRadar`, `InfoTip` |
| Interruptor de barras y radar | `SegmentedSwitch` |
| Estados y sus motivos | `StateBlock`, `StateMotif`, `Silhouette` |
| Portada del panel derecho | `Cover`, `KeyCap` |
| Botones e íconos | `AppButton`, `AppIconButton`, `BusySpinner`, `AppIcon` |
| Base de todo control y piezas de movimiento | `Pressable`, `PressScale`, `Entrance`, `FitText` |
