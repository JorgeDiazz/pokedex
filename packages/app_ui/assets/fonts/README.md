# Fuentes empaquetadas

Las dos familias del diseño viajan con la app: nada descarga una fuente en ejecución ([decisión 0004](../../../../docs/decisions/0004-offline-on-web.md)). Se declaran en un solo lugar, el `pubspec.yaml` de este paquete, y `AppFonts` las nombra con el prefijo `packages/app_ui/`.

| Familia | Archivo | Tamaño | Original | Tamaño del original |
|---|---|---|---|---|
| Big Shoulders Display | `big_shoulders_display/BigShouldersDisplay-Subset.ttf` | 49.312 bytes | `BigShouldersDisplay[wght].ttf`, versión 2.002 | 219.532 bytes |
| Recursive y Recursive Mono | `recursive/Recursive-Subset.ttf` | 92.272 bytes | `Recursive[CASL,CRSV,MONO,slnt,wght].ttf`, versión 1.085 | 2.379.132 bytes |

En total, 141.584 bytes en lugar de 2.598.664: el 5,4 %.

## De dónde salen

Del repositorio de Google Fonts, <https://github.com/google/fonts>, carpetas `ofl/bigshouldersdisplay` y `ofl/recursive`, descargadas el 18 de diciembre de 2026. Suma SHA-256 de cada original:

```
60e208dc276a1c35fc5b62e94f9fb959c40c11783a9eb7548175c14b1fbeb720  BigShouldersDisplay[wght].ttf
653221ca467f4732fe6856ac493f6c409e9f56a7674abe36b2364acc89796f7c  Recursive[CASL,CRSV,MONO,slnt,wght].ttf
```

## Licencia

Las dos están bajo la SIL Open Font License 1.1. El texto de cada una está junto a su archivo, en `OFL.txt`, y viaja también dentro del propio archivo: el aviso de copyright y la licencia se conservan en su tabla de nombres.

Los archivos empaquetados son versiones modificadas: un subconjunto de los originales. La licencia lo permite con estas condiciones, y así se cumplen:

- Cada copia lleva el aviso de copyright y la licencia. Van junto al archivo y dentro de él.
- Una versión modificada no puede usar un nombre reservado. Ninguno de los dos `OFL.txt` declara un nombre reservado, así que las familias conservan su nombre.
- La versión modificada sigue bajo la misma licencia, completa.
- No se venden por separado ni se usa el nombre de sus autores para promocionar nada.

## Qué conserva cada archivo

El prototipo pide a Google Fonts el peso de 500 a 900 de Big Shoulders Display, y de Recursive el peso de 400 a 900 y el eje `MONO` de 0 a 1. La app usa menos:

| Archivo | Ejes que conserva | Ejes fijados |
|---|---|---|
| Big Shoulders Display | `wght` de 800 a 900: los nombres y los números van en 800 y los numerales gigantes en 900 | Ninguno |
| Recursive | `wght` de 400 a 700 y `MONO` de 0 a 1: el texto usa 400, 500, 600 y 700, y las cifras alineadas usan `MONO` en 1 | `CASL` en 0, `slnt` en 0 y `CRSV` en 0,5, que son sus valores por defecto: trazo lineal, sin inclinación y formas redondas |

Los caracteres son los 208 de [`charset.txt`](charset.txt): latín básico y suplemento Latin-1, que cubren el español y el inglés con sus acentos, la ñ y los signos de apertura; Œ y œ; rayas, comillas tipográficas, viñeta y puntos suspensivos; el euro; las cuatro flechas de los atajos de teclado; el signo menos, y el triángulo de un valor que supera la escala.

Se conservan las funciones tipográficas que un navegador aplica por defecto, como el interletraje. Se quitan las instrucciones de ajuste a la rejilla, que Flutter no usa. Ninguna de las dos familias trae la función `tnum`: Recursive ya dibuja las cifras con el mismo ancho, y Big Shoulders Display no tiene cifras tabulares.

Recursive se declara dos veces con el mismo archivo, como `Recursive` y como `Recursive Mono`. Los estilos de cifras piden la segunda con el eje `MONO` en 1. Si algún día se cambia a archivos estáticos, basta con declarar uno distinto en cada familia: el código no cambia.

## Cómo se produjeron

Con fontTools 4.69.1, desde un directorio que tenga los dos originales y `charset.txt`. Con `--no-recalc-timestamp` el resultado es el mismo byte a byte cada vez.

```sh
python3 -m venv venv && venv/bin/pip install fonttools==4.69.1

venv/bin/fonttools varLib.instancer "BigShouldersDisplay[wght].ttf" \
  wght=800:900 --no-recalc-timestamp -o display.ttf
venv/bin/pyftsubset display.ttf --unicodes-file=charset.txt \
  --layout-features+=tnum --name-IDs='*' --name-languages='*' \
  --notdef-outline --no-hinting --no-recalc-timestamp \
  --output-file=BigShouldersDisplay-Subset.ttf

venv/bin/fonttools varLib.instancer "Recursive[CASL,CRSV,MONO,slnt,wght].ttf" \
  CASL=0 slnt=0 CRSV=0.5 wght=400:700 MONO=0:1 --no-recalc-timestamp -o text.ttf
venv/bin/pyftsubset text.ttf --unicodes-file=charset.txt \
  --layout-features+=tnum --name-IDs='*' --name-languages='*' \
  --notdef-outline --no-hinting --no-recalc-timestamp \
  --output-file=Recursive-Subset.ttf
```

Suma SHA-256 de cada resultado:

```
2645128d9ee6ca25664b3350f3c5a98bf6102a2d53473b10d19afa6d47b5e3bd  BigShouldersDisplay-Subset.ttf
8daca82be2f14e18c3f579c7a2a63c44677c378298f5e91c705d1cf8eb5be2d1  Recursive-Subset.ttf
```

## Cómo se comprobó que dibujan lo mismo

[`verify.py`](verify.py) dibuja cada carácter desde el original y desde el archivo empaquetado, en cada combinación de ejes que la app usa, y compara los contornos y los anchos.

```sh
venv/bin/python verify.py "BigShouldersDisplay[wght].ttf" \
  BigShouldersDisplay-Subset.ttf wght=800,900
venv/bin/python verify.py "Recursive[CASL,CRSV,MONO,slnt,wght].ttf" \
  Recursive-Subset.ttf wght=400,500,600,700 MONO=0,1 -- CASL=0 slnt=0 CRSV=0.5
```

| Archivo | Lugares comparados | Mayor diferencia de contorno | Mayor diferencia de ancho |
|---|---|---|---|
| Big Shoulders Display | 208 caracteres en 2 pesos | 0,95 de 2000 unidades | 0 |
| Recursive | 208 caracteres en 4 pesos y 2 valores de `MONO` | 2,56 de 1000 unidades | 0 |

La diferencia sale de redondear otra vez al limitar un eje. En un texto de 16 px, 2,56 unidades de 1000 son 0,04 px.

En el motor de pruebas de Flutter, en macOS, un texto con peso 600 o 700 cubre la misma cantidad de tinta que con el archivo estático de ese peso, con una diferencia menor del 0,2 %: el peso mueve el eje y no se añade negrita simulada. En un dispositivo Android y en Web no se ha medido: se comprueba al correr la app en el bloque de pantallas.

## Si aparece un carácter que no está

- **Lo que entrega PokéAPI no lo necesita.** Los nombres que la app muestra de la API usan solo letras minúsculas sin acento, cifras y el guion: se comprobó el 18 de diciembre de 2026 sobre los 1.351 Pokémon, las 375 habilidades, los 21 tipos y las 9 estadísticas de sus listados.
- **Las traducciones sí pueden.** Un texto nuevo con un carácter que no esté en `charset.txt` se dibuja con la siguiente familia de la lista de respaldo de su estilo que lo tenga. Se vio en el motor de pruebas: con Roboto cargada, una letra cirílica y una ő salen en Roboto, no como recuadros. En Android y en iOS responde además la fuente del sistema. En Web no hay fuentes del sistema: si ninguna familia cargada lo tiene, el motor lo pide a un servidor de fuentes, y sin conexión dibuja un recuadro. Por eso el carácter se añade aquí antes de usarlo, y los archivos se vuelven a producir: `test/l10n/fonts_test.dart` lee la tabla de caracteres de cada archivo empaquetado, no `charset.txt`, y falla si una traducción usa uno que alguna de las dos fuentes no dibuja.
- **En los tests** una familia que no está cargada se dibuja con la fuente de pruebas, que son recuadros.

## Para cambiar los caracteres o los ejes

1. Editar `charset.txt` o los ejes de los comandos de arriba.
2. Repetir los comandos y `verify.py` con los originales.
3. Reemplazar los archivos y anotar aquí los tamaños y las sumas nuevas.

Los golden de CI no cambian: se dibujan con la fuente de pruebas y no ven estos archivos. Los de plataforma, que se generan en local para mirarlos, sí.
