# 0002. Imagen del listado sin peticiones extra

## Contexto

El endpoint de listado solo devuelve nombre y URL de cada Pokémon. La prueba pide resolver la imagen sin disparar cientos de peticiones (A-3).

Verificado contra la API el 17 de diciembre de 2026:

- La URL de cada resultado termina en el id: `.../pokemon/25/`.
- Los ids no son consecutivos: del 1 al 1025 y del 10001 al 10326.
- El sprite pequeño vive en `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/{id}.png`, pesa entre 0,6 y 4 KB y existe también para los ids altos que probamos.
- La respuesta de detalle pesa entre 94 y 500 KB sin comprimir.

## Opciones

1. **Pedir el detalle de cada ítem.** Veinte peticiones pesadas por página. Es justo lo que la prueba pide evitar.
2. **Usar la API GraphQL de PokéAPI.** Traería nombre, id e imagen en una consulta. Descartada: el enunciado fija los dos endpoints REST.
3. **Derivar la URL del sprite a partir del id.** Ninguna petición a la API más allá de la página.

## Decisión

Opción 3. El id se extrae de la URL del resultado (G-D1) y con él se arma la URL del sprite.

El arte oficial, que pesa entre 118 y 220 KB, se usa solo en el detalle, y su URL se toma del campo que trae la respuesta de detalle.

## Qué sacrificamos

- Dependemos de una convención de rutas del repositorio de sprites, que no es un contrato de la API.
- El sprite mide 96 px. Agrandado se ve pixelado, así que el diseño lo muestra pequeño y sin suavizado.

## Qué nos haría cambiar

- Que falten sprites o cambie la convención. Hoy un sprite ausente muestra una imagen de relleno (AC-L13).
- Un backend propio que entregue la URL de la imagen en el mismo listado.
