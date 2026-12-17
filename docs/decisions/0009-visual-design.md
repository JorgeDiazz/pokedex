# 0009. Diseño visual

## Contexto

La prueba evalúa calidad de interfaz y experiencia (E-1) en móvil y en Web. Muchas entregas se parecen entre sí: tarjetas con sombra y un color por tipo de Pokémon llenando la pantalla. El diseño se hizo antes del código, en un lienzo con todas las pantallas y sus estados, para que ninguna pantalla se implemente de memoria.

El lienzo tiene 27 tableros: los ocho estados del listado, los cinco del detalle, dos paneles en escritorio y en horizontal, tema oscuro, texto ampliado, componentes y tokens.

## Opciones

1. **Tarjetas de color por tipo.** Es lo esperado en una Pokédex. Llamativo, pero el color deja de significar algo cuando lo cubre todo.
2. **Material 3 por defecto**, con una semilla de color. Correcto y genérico.
3. **Obra de consulta.** Tinta sobre papel, un índice con líneas finas, sin tarjetas ni sombras. El color queda reservado para los tipos.

## Decisión

Opción 3.

- **Superficies neutras y color con significado.** El color aparece solo en el chip de tipo, el fondo del arte y las barras de estadísticas. Así un tipo se reconoce de un vistazo.
- **Sin elevación.** La jerarquía se marca con tono de superficie y líneas, no con sombras.
- **Una sola familia tipográfica, Recursive**, con licencia abierta. Es variable: el mismo archivo da la letra de texto y, moviendo un eje, la monoespaciada que usan todos los números. Los números del listado quedan alineados sin una segunda fuente. Se empaqueta en la app ([0004](0004-offline-on-web.md)).
- **Tema claro y oscuro** con los mismos roles de color. Cada tipo tiene acento, fondo de chip y texto para cada tema, con contraste de texto de 7,6 a 1 o más.
- **Medidas.** Espaciado en la escala 4, 8, 12, 16, 20, 24, 32, 40 y 48. Radios 4, 8, 12 y 20. El panel del listado ocupa el 40 % del ancho, entre 320 y 400 px. Fila mínima de 72 px y áreas táctiles de 48.

Los tokens y la especificación de cada pantalla se exportan del lienzo a `design/` y se implementan en `app_ui` ([0008](0008-ai-harness.md), G-U4).

## Por verificar durante la construcción

- El lienzo no puede cargar imágenes externas, así que los sprites y el arte aparecen como marcadores. El aspecto con imágenes reales se revisa en la app.
- El lienzo dibuja el texto ampliado al 150 %. El criterio pide 200 % (AC-R8): se comprueba en los tests de widgets.
- Que Flutter aplique el eje monoespaciado de Recursive igual en Android, iOS y Web.

## Qué sacrificamos

- Menos impacto visual inmediato que una pantalla llena de color.
- Sin sombras, la separación entre paneles depende de que los tonos de superficie se distingan bien en pantallas de baja calidad.
- Una fuente variable pesa más que una estática.

## Qué nos haría cambiar

- Pruebas con usuarios que no distingan las zonas de la pantalla: un nivel de elevación para el panel de detalle.
- Una marca con colores propios: los roles de color ya están separados de los acentos de tipo, así que se cambia el tema sin tocar las pantallas.
